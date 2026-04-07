import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ai_influencer/core/api/api_client.dart';
import 'package:ai_influencer/core/errors/failures.dart';
import 'package:ai_influencer/core/prompts/prompt_catalog.dart';
import 'package:ai_influencer/domain/entities/character.dart';
import 'package:ai_influencer/domain/entities/generated_image.dart';
import 'package:ai_influencer/domain/repositories/replicate_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReplicateRepositoryImpl implements ReplicateRepository {
  final ApiClient apiClient;
  final PromptCatalog promptCatalog;

  // Pinned Nano Banana 2 version from Replicate model metadata.
  static const String nanoBananaVersion =
      '71516450bdbeafc41df33ad538bc8cc6a90f80038a563b1260531c02d694f4fd';

  ReplicateRepositoryImpl(this.apiClient, this.promptCatalog);

  @override
  Future<Either<Failure, Character>> createCharacter({
    required String name,
    required Map<String, dynamic> dnaJson,
  }) async {
    try {
      final character = Character(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'current_user',
        name: name,
        dnaJson: dnaJson,
        createdAt: DateTime.now(),
      );

      return Right(character);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<GeneratedImage>>> generateScene({
    required String characterId,
    required Map<String, dynamic> sceneJson,
    required Map<String, dynamic> characterLock,
    int? seed,
  }) async {
    try {
      final String prompt = _buildPrompt(
        characterLock: characterLock,
        sceneJson: sceneJson,
        seed: seed,
      );
      final imageInput = await _buildImageInput(sceneJson);
      const maxPredictionAttempts = 3;
      var predictionAttempt = 0;

      while (predictionAttempt < maxPredictionAttempts) {
        final response = await apiClient.dio.post(
          'predictions',
          data: {
            "version": nanoBananaVersion,
            "input": {
              "prompt": prompt,
              "aspect_ratio": _resolveAspectRatio(sceneJson),
              "resolution": _resolveResolution(sceneJson),
              "output_format": "jpg",
              if (imageInput.isNotEmpty) "image_input": imageInput,
            },
          },
        );

        final predictionId = response.data['id'];
        String status = response.data['status'];
        String? predictionError = response.data['error']?.toString();
        String? predictionLogs = response.data['logs']?.toString();

        // 2. Poll until success, failure, or timeout
        int retryCount = 0;
        const int maxRetries = 60; // ~180s max for 3s poll

        while (status != 'succeeded' &&
            status != 'failed' &&
            status != 'canceled' &&
            retryCount < maxRetries) {
          await Future.delayed(const Duration(seconds: 3));
          final pollResponse = await apiClient.dio.get(
            'predictions/$predictionId',
          );
          status = pollResponse.data['status'];
          predictionError = pollResponse.data['error']?.toString();
          predictionLogs = pollResponse.data['logs']?.toString();

          if (status == 'succeeded') {
            final imageUrl = pollResponse.data['output'] is List
                ? pollResponse.data['output'][0]
                : pollResponse.data['output'];
            final localImagePath = await _persistImageLocally(
              imageUrl.toString(),
              predictionId.toString(),
            );

            final generatedImage = GeneratedImage(
              id: predictionId,
              characterId: characterId,
              userId: 'current_user',
              imageUrl: localImagePath,
              sceneJson: sceneJson,
              fullPromptPayload: pollResponse.data['input'],
              style: sceneJson['style'] ?? 'photorealistic',
              createdAt: DateTime.now(),
            );

            return Right([generatedImage]);
          }
          retryCount++;
        }

        if (_isHighDemandFailure(predictionError, predictionLogs) &&
            predictionAttempt < maxPredictionAttempts - 1) {
          await Future.delayed(Duration(seconds: 4 * (predictionAttempt + 1)));
          predictionAttempt++;
          continue;
        }

        return Left(
          ServerFailure(
            _predictionFailureMessage(
              status: status,
              predictionError: predictionError,
              predictionLogs: predictionLogs,
            ),
          ),
        );
      }

      return const Left(
        ServerFailure(
          'Generation failed because the image service stayed overloaded. Please try again in a minute.',
        ),
      );
    } on DioException catch (e) {
      return Left(ServerFailure(_mapNetworkError(e)));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<List<String>> _buildImageInput(Map<String, dynamic> sceneJson) async {
    final reference = sceneJson['reference_image_url']?.toString().trim();
    if (reference == null || reference.isEmpty) {
      return const [];
    }

    final prepared = await _prepareImageInput(reference);
    if (prepared == null || prepared.isEmpty) {
      return const [];
    }

    return [prepared];
  }

  Future<String?> _prepareImageInput(String path) async {
    final uri = Uri.tryParse(path);
    final isRemote =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (isRemote) {
      return path;
    }

    final file = File(path);
    if (!await file.exists()) {
      return null;
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      return null;
    }

    final mimeType = _mimeTypeFromPath(path);
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  String _mimeTypeFromPath(String path) {
    final extension = path.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  String _resolveAspectRatio(Map<String, dynamic> sceneJson) {
    final meta = sceneJson['meta'] as Map<String, dynamic>? ?? {};
    final raw = (meta['aspect_ratio'] ?? sceneJson['aspect_ratio'] ?? '9:16')
        .toString();
    const allowed = {
      'match_input_image',
      '1:1',
      '1:4',
      '1:8',
      '2:3',
      '3:2',
      '3:4',
      '4:1',
      '4:3',
      '4:5',
      '5:4',
      '8:1',
      '9:16',
      '16:9',
      '21:9',
    };
    return allowed.contains(raw) ? raw : '9:16';
  }

  String _resolveResolution(Map<String, dynamic> sceneJson) {
    final meta = sceneJson['meta'] as Map<String, dynamic>? ?? {};
    final raw = (meta['resolution'] ?? '').toString().toLowerCase();
    if (raw.contains('4k') || raw.contains('8k')) {
      return '4K';
    }
    if (raw.contains('2k')) {
      return '2K';
    }
    return '1K';
  }

  String _predictionFailureMessage({
    required String status,
    String? predictionError,
    String? predictionLogs,
  }) {
    final error = predictionError?.trim();
    if (_isHighDemandFailure(predictionError, predictionLogs)) {
      return 'Generation failed because Nano Banana 2 is overloaded right now. Please wait a moment and try again.';
    }
    if (error != null && error.isNotEmpty && error != 'null') {
      return 'Generation failed: $error';
    }

    final logs = predictionLogs?.trim();
    if (logs != null && logs.isNotEmpty && logs != 'null') {
      final condensedLogs = logs
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .take(4)
          .join(' | ');
      if (condensedLogs.isNotEmpty) {
        return 'Generation failed: $condensedLogs';
      }
    }

    return 'Generation timed out or failed with status: $status';
  }

  bool _isHighDemandFailure(String? predictionError, String? predictionLogs) {
    final haystack = '${predictionError ?? ''} ${predictionLogs ?? ''}'
        .toLowerCase();
    return haystack.contains('high demand') ||
        haystack.contains('service is currently unavailable') ||
        haystack.contains('(e003)');
  }

  String _mapNetworkError(DioException error) {
    final errorText = [
      error.message,
      error.error?.toString(),
      error.response?.data?.toString(),
    ].whereType<String>().join(' ');

    if (error.response?.statusCode == 429) {
      return 'The image service is rate limiting requests right now. Please wait a few seconds and try again.';
    }

    if (errorText.contains('Failed host lookup') ||
        error.error is SocketException) {
      return 'The device could not resolve api.replicate.com. This is a phone network or DNS issue, not a prompt issue. Try switching between Wi-Fi and cellular, and disable VPN, Private Relay, or custom DNS if enabled.';
    }

    return error.message ?? 'API request failed.';
  }

  Future<String> _persistImageLocally(
    String remoteImageUrl,
    String fileId,
  ) async {
    try {
      final response = await Dio().get<List<int>>(
        remoteImageUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        return remoteImageUrl;
      }

      final uri = Uri.tryParse(remoteImageUrl);
      final extension = uri != null && uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last.split('.').last
          : 'webp';
      final fileName = '$fileId.$extension';
      
      try {
        final supabase = Supabase.instance.client;
        await supabase.storage.from('images').uploadBinary(
          fileName,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            contentType: _mimeTypeFromPath(fileName),
            upsert: true,
          ),
        );
        return supabase.storage.from('images').getPublicUrl(fileName);
      } catch (e) {
        final appDirectory = await getApplicationDocumentsDirectory();
        final imagesDirectory = Directory(
          '${appDirectory.path}/generated_images',
        );
        if (!await imagesDirectory.exists()) {
          await imagesDirectory.create(recursive: true);
        }

        final file = File('${imagesDirectory.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      }
    } catch (_) {
      return remoteImageUrl;
    }
  }

  String _buildPrompt({
    required Map<String, dynamic> characterLock,
    required Map<String, dynamic> sceneJson,
    int? seed,
  }) {
    final hair = characterLock['hair'] as Map<String, dynamic>? ?? {};
    final eyes = characterLock['eyes'] is Map<String, dynamic>
        ? characterLock['eyes'] as Map<String, dynamic>
        : <String, dynamic>{'color': characterLock['eyes']};
    final skin = characterLock['skin'] as Map<String, dynamic>? ?? {};
    final face = characterLock['face'] as Map<String, dynamic>? ?? {};
    final body = characterLock['body'] as Map<String, dynamic>? ?? {};
    final style = characterLock['style'] as Map<String, dynamic>? ?? {};
    final meta = sceneJson['meta'] as Map<String, dynamic>? ?? {};
    final styleHints = (sceneJson['style_hints'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
    final agePrompt = _buildAgePrompt(characterLock['age']);
    final identityMode = sceneJson['identity_mode']?.toString() ?? 'strict';
    final isLooseIdentity = identityMode == 'loose';
    final negativeGuidance = promptCatalog.generation.negativePrompt
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .take(10)
        .join(', ');

    final segments = <String>[
      'Photorealistic smartphone photo of a real person, never illustrated, never CGI, never beauty-filtered.',
      if (seed != null) 'Variation hint $seed.',
      if (agePrompt.isNotEmpty) agePrompt,
      isLooseIdentity ? 'Starter identity direction:' : 'Identity lock:',
      if (characterLock['name'] != null) 'name ${characterLock['name']}',
      if (characterLock['age'] != null) 'age ${characterLock['age']}',
      if (characterLock['ethnicity'] != null)
        'ethnicity ${characterLock['ethnicity']}',
      if (characterLock['gender'] != null) 'gender ${characterLock['gender']}',
      if (characterLock['niche'] != null) 'niche ${characterLock['niche']}',
      if (hair['color'] != null || (!isLooseIdentity && hair['style'] != null))
        'hair ${[
          hair['color'],
          if (!isLooseIdentity) hair['style'],
          if (!isLooseIdentity) hair['length'],
          if (!isLooseIdentity) hair['volume'],
        ].whereType<Object>().join(' ')}'.trim(),
      if (eyes['color'] != null ||
          (!isLooseIdentity && eyes['shape'] != null))
        'eyes ${[
          eyes['color'],
          if (!isLooseIdentity) eyes['shape'],
        ].whereType<Object>().join(' ')}'.trim(),
      if (skin.isNotEmpty && !isLooseIdentity)
        'skin ${[
          skin['tone'],
          skin['undertone'],
          skin['texture'],
          skin['details'],
        ].whereType<Object>().join(' ')}'.trim(),
      if (face.isNotEmpty && !isLooseIdentity)
        'face ${[
          face['shape'],
          face['eyebrows'],
          face['nose'],
          face['lips'],
          face['signature_feature'],
        ].whereType<Object>().join(' ')}'.trim(),
      if (body.isNotEmpty && !isLooseIdentity)
        'body ${[
          body['type'],
          body['height'],
          body['frame'],
        ].whereType<Object>().join(' ')}'.trim(),
      if (style['fashion'] != null) 'fashion style ${style['fashion']}',
      if (characterLock['vibe'] != null) 'vibe ${characterLock['vibe']}',
      'Scene:',
      if (sceneJson['subject'] != null) 'action ${sceneJson['subject']}',
      if (sceneJson['location'] != null) 'location ${sceneJson['location']}',
      if (sceneJson['time'] != null) 'time ${sceneJson['time']}',
      if (sceneJson['atmosphere'] != null)
        'atmosphere ${sceneJson['atmosphere']}',
      if (sceneJson['pose'] != null) 'pose ${sceneJson['pose']}',
      if (sceneJson['expression'] != null)
        'expression ${sceneJson['expression']}',
      if (sceneJson['outfit'] != null) 'outfit ${sceneJson['outfit']}',
      if (sceneJson['environment'] != null)
        'environment ${sceneJson['environment']}',
      'Capture style:',
      if (meta['quality'] != null) 'quality ${meta['quality']}',
      if (meta['resolution'] != null) 'resolution ${meta['resolution']}',
      if (meta['camera'] != null) 'camera ${meta['camera']}',
      if (meta['lens'] != null) 'lens ${meta['lens']}',
      if (meta['aspect_ratio'] != null) 'aspect ratio ${meta['aspect_ratio']}',
      if (meta['style'] != null) 'style ${meta['style']}',
      if (sceneJson['style'] != null)
        sceneJson['style'].toString()
      else
        promptCatalog.generation.defaultStyle,
      ...styleHints,
      ..._realismBoostersForMode(isLooseIdentity),
      if (sceneJson['reference_image_url'] != null)
        'Use the provided reference image as the exact same person identity. Match face geometry, age appearance, ethnicity, eye shape, nose shape, lip shape, hairline, and overall likeness.',
      if (sceneJson['identity_mode'] == 'strict')
        'Strict identity lock enabled: preserve the same facial identity and same visible age across every generation.',
      if (sceneJson['identity_mode'] == 'loose')
        'Starter candidate mode: generate visibly distinct candidate people who all fit the same age, ethnicity, gender, vibe, and niche brief. Do not create near-duplicate faces. Allow natural variation in hairstyle, outfit, camera distance, facial micro-details, and framing while keeping the same broad DNA direction.',
      if (negativeGuidance.isNotEmpty)
        'Avoid: $negativeGuidance.',
      'Natural sensor noise, slight real phone softness, believable shadows, true-to-life proportions.',
    ];

    return segments
        .where((part) => part.trim().isNotEmpty)
        .map((part) => part.trim())
        .join(' ');
  }

  String _buildAgePrompt(dynamic rawAge) {
    final ageText = rawAge?.toString().trim();
    if (ageText == null || ageText.isEmpty) {
      return '';
    }

    final numericAge = int.tryParse(ageText);
    if (numericAge == null) {
      return 'The subject is $ageText years old. Keep the appearance age-accurate and do not make them look younger.';
    }

    if (numericAge >= 50) {
      return 'The subject is clearly $numericAge years old with realistic mature facial features, natural skin texture, and age-appropriate proportions. Do not de-age the person.';
    }
    if (numericAge >= 35) {
      return 'The subject is about $numericAge years old with believable age-appropriate facial features. Do not make the person look like they are in their 20s.';
    }
    if (numericAge >= 18) {
      return 'The subject is about $numericAge years old and should look age-accurate.';
    }

    return 'The subject is $numericAge years old and should look age-accurate.';
  }

  List<String> _realismBoostersForMode(bool isLooseIdentity) {
    if (!isLooseIdentity) {
      return promptCatalog.generation.realismBoosters;
    }

    return promptCatalog.generation.realismBoosters.where((item) {
      final lower = item.toLowerCase();
      return !lower.contains('exact identity') &&
          !lower.contains('face geometry') &&
          !lower.contains('hairline');
    }).toList();
  }
}
