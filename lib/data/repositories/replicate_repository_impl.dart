import 'dart:convert';
import 'dart:io';

import 'package:ai_influencer/core/api/api_client.dart';
import 'package:ai_influencer/core/errors/failures.dart';
import 'package:ai_influencer/core/prompts/prompt_catalog.dart';
import 'package:ai_influencer/core/services/supabase_service.dart';
import 'package:ai_influencer/domain/entities/character.dart';
import 'package:ai_influencer/domain/entities/generated_image.dart';
import 'package:ai_influencer/domain/entities/generated_video.dart';
import 'package:ai_influencer/domain/repositories/replicate_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReplicateRepositoryImpl implements ReplicateRepository {
  final ApiClient apiClient;
  final PromptCatalog promptCatalog;

  // GPT Image 2 — official model on Replicate (no version hash needed).
  static const String _model = 'openai/gpt-image-2';

  ReplicateRepositoryImpl(this.apiClient, this.promptCatalog);

  /// Gerçek auth user id'sini al, yoksa fallback.
  String get _currentUserId =>
      SupabaseService.instance.currentUserId ?? 'current_user';

  @override
  Future<Either<Failure, Character>> createCharacter({
    required String name,
    required Map<String, dynamic> dnaJson,
  }) async {
    try {
      final character = Character(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: _currentUserId,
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
    String quality = 'low',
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
            "version": _model,
            "input": {
              "prompt": prompt,
              "aspect_ratio": _resolveAspectRatio(sceneJson),
              "quality": _resolveQuality(quality),
              "output_format": "jpeg",
              "number_of_images": 1,
              if (imageInput.isNotEmpty) "input_images": imageInput,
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
              userId: _currentUserId,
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

  String _resolveQuality(String quality) {
    final normalized = quality.trim().toLowerCase();
    const allowed = {'low', 'medium', 'high'};
    return allowed.contains(normalized) ? normalized : 'low';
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
    final raw = (meta['aspect_ratio'] ?? sceneJson['aspect_ratio'] ?? '2:3')
        .toString();
    // GPT Image 2 only supports these three aspect ratios.
    const allowed = {'1:1', '2:3', '3:2'};
    // Map common portrait ratios to 2:3, landscape to 3:2.
    if (allowed.contains(raw)) return raw;
    if (raw == '9:16' || raw == '4:5' || raw == '3:4') return '2:3';
    if (raw == '16:9' || raw == '5:4' || raw == '4:3') return '3:2';
    return '2:3'; // default portrait for influencer content
  }

  String _predictionFailureMessage({
    required String status,
    String? predictionError,
    String? predictionLogs,
  }) {
    final error = predictionError?.trim();
    if (_isTransientModelFailure(predictionError, predictionLogs)) {
      return _transientModelFailureMessage(predictionError, predictionLogs);
    }
    if (error != null && error.isNotEmpty && error != 'null') {
      if (error.toLowerCase().contains('sensitive') || error.contains('E005')) {
        return 'Yapay Zeka Güvenlik Filtresi (NSFW): Girdiğiniz bazı kelimeler (kıyafet, poz veya vücut tanımlamaları) modelin hassas içerik filtresine takıldı. Lütfen kelimeleri yumuşatarak (örn: "bikini" yerine "summer beachwear") tekrar deneyin.';
      }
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

  String _transientModelFailureMessage(
    String? predictionError,
    String? predictionLogs,
  ) {
    final haystack = '${predictionError ?? ''} ${predictionLogs ?? ''}'
        .toLowerCase();

    if (haystack.contains('readtimeout') || haystack.contains('timeout')) {
      return 'GPT Image 2 took too long to respond. Please wait 30 seconds and try again.';
    }

    return 'GPT Image 2 is overloaded right now. Please wait 30 seconds and try again.';
  }

  bool _isTransientModelFailure(
    String? predictionError,
    String? predictionLogs,
  ) {
    return _isHighDemandFailure(predictionError, predictionLogs) ||
        _isTimeoutFailure(predictionError, predictionLogs);
  }

  bool _isHighDemandFailure(String? predictionError, String? predictionLogs) {
    final haystack = '${predictionError ?? ''} ${predictionLogs ?? ''}'
        .toLowerCase();
    return haystack.contains('high demand') ||
        haystack.contains('service is currently unavailable') ||
        haystack.contains('(e003)');
  }

  bool _isTimeoutFailure(String? predictionError, String? predictionLogs) {
    final haystack = '${predictionError ?? ''} ${predictionLogs ?? ''}'
        .toLowerCase();
    return haystack.contains('readtimeout') ||
        haystack.contains('timed out') ||
        haystack.contains('timeout');
  }

  String _mapNetworkError(DioException error) {
    final errorText = [
      error.message,
      error.error?.toString(),
      error.response?.data?.toString(),
    ].whereType<String>().join(' ');

    if (error.response?.statusCode == 422) {
      final detail = error.response?.data?.toString() ?? 'unknown';
      return 'Invalid request to GPT Image 2: $detail';
    }

    if (error.response?.statusCode == 429) {
      return 'The image service is rate limiting requests right now. Please wait a few seconds and try again.';
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        errorText.toLowerCase().contains('timeout')) {
      return 'GPT Image 2 took too long to respond. Please wait 30 seconds and try again.';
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
        await supabase.storage
            .from('images')
            .uploadBinary(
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
      'Real candid smartphone photo of an adult person, as if captured on a phone by a friend or by the subject. Not a studio shoot, not CGI, not a beauty-filtered portrait, not a fashion campaign.',
      if (seed != null)
        'Unique person variant seed $seed — this seed MUST produce a completely different individual from any other seed.',
      if (agePrompt.isNotEmpty) agePrompt,
      if (!isLooseIdentity) 'Identity lock:',
      if (!isLooseIdentity && characterLock['name'] != null)
        'name ${characterLock['name']}',
      if (characterLock['age'] != null) 'age ${characterLock['age']}',
      if (characterLock['gender'] != null) 'gender ${characterLock['gender']}',
      if (characterLock['ethnicity'] != null)
        'ethnicity ${characterLock['ethnicity']}',
      if (characterLock['niche'] != null) 'niche ${characterLock['niche']}',
      // ── Hair & eyes: ALWAYS sent (user's choice) in both modes ──
      if (hair['color'] != null || hair['style'] != null)
        'hair ${[hair['color'], hair['style'], if (!isLooseIdentity) hair['length'], if (!isLooseIdentity) hair['volume']].whereType<Object>().join(' ')}'
            .trim(),
      if (eyes['color'] != null)
        'eyes ${[eyes['color'], if (!isLooseIdentity) eyes['shape']].whereType<Object>().join(' ')}'
            .trim(),
      // ── Body type: ALWAYS sent ──
      if (body['type'] != null) 'body type ${body['type']}',
      // ── LOOSE MODE: diversity direction defines FACE STRUCTURE only ──
      if (isLooseIdentity && sceneJson['diversity_direction'] != null)
        'FACE STRUCTURE FOR THIS CANDIDATE (must follow exactly): ${sceneJson['diversity_direction']}. Generate a distinct believable face with this bone structure and vibe. Avoid doll-like, model-template, or overly symmetrical proportions.',
      // ── STRICT MODE: full detailed DNA lock ──
      if (skin.isNotEmpty && !isLooseIdentity)
        'skin ${[skin['tone'], skin['undertone'], skin['texture'], skin['details']].whereType<Object>().join(' ')}'
            .trim(),
      if (face.isNotEmpty && !isLooseIdentity)
        'face ${[face['shape'], face['eyebrows'], face['nose'], face['lips'], face['signature_feature']].whereType<Object>().join(' ')}'
            .trim(),
      if (body.isNotEmpty && !isLooseIdentity)
        'body ${[body['type'], body['height'], body['frame']].whereType<Object>().join(' ')}'
            .trim(),
      if (style['fashion'] != null && !isLooseIdentity)
        'fashion style ${style['fashion']}',
      if (!isLooseIdentity && characterLock['vibe'] != null)
        'vibe ${characterLock['vibe']}',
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
      if (sceneJson['reference_image_url'] != null &&
          sceneJson['source_mode'] == 'user_face')
        'The provided reference image is a real photo of the person. Use it as the identity anchor: preserve face shape, eye spacing, nose, lips, jawline, hairline, skin texture, and visible age. Do not beautify or de-age the person; keep natural asymmetry and normal phone-camera texture.',
      if (sceneJson['reference_image_url'] != null &&
          sceneJson['source_mode'] != 'user_face')
        'Use the provided reference image as the same person identity. Match face geometry, visible age, ethnicity, eye shape, nose shape, lip shape, hairline, and overall likeness while keeping a natural phone-photo look.',
      if (sceneJson['identity_mode'] == 'strict')
        'Strict identity lock enabled: preserve the same facial identity and visible age across every generation. Keep natural skin texture, small asymmetries, real expression lines, stray hairs, and ordinary camera imperfections.',
      if (sceneJson['identity_mode'] == 'loose')
        'CANDIDATE GENERATION MODE: Create a distinct believable adult who could be a real social-media creator. Attractive but not perfect: natural asymmetry, normal skin texture, realistic hair, varied facial proportions, and a real expression. Follow the appearance direction without making a poreless doll face.',
      if (negativeGuidance.isNotEmpty) 'Avoid: $negativeGuidance.',
      'Everyday phone-photo realism: believable shadows, true-to-life proportions, subtle pores, fine skin texture, slight lens distortion, natural crop, fabric wrinkles, imperfect posture, realistic hands, no poreless beauty-filter finish.',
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

  // ─────────────────────────────────────────────
  // VIDEO GENERATION — Vidu Q3 Turbo (image-to-video)
  // ─────────────────────────────────────────────

  /// Vidu Q3 Turbo modeli
  static const String _videoModel = 'vidu/q3-turbo';

  @override
  Future<Either<Failure, GeneratedVideo>> generateVideo({
    required String characterId,
    required String sourceImageUrl,
    required String prompt,
    required int duration,
    required int resolution,
    required bool audio,
  }) async {
    try {
      // Kaynak resmi hazırla (lokal dosya ise base64'e çevir veya URL kullan)
      final imageInput = await _prepareImageInput(sourceImageUrl);
      if (imageInput == null || imageInput.isEmpty) {
        return const Left(
          ServerFailure(
            'Source image could not be loaded for video generation.',
          ),
        );
      }

      // Çözünürlük string formatı: "540p", "720p", "1080p"
      final resolutionStr = '${resolution}p';

      final response = await apiClient.dio.post(
        'models/$_videoModel/predictions',
        data: {
          "input": {
            "prompt": prompt,
            "start_image": imageInput,
            "duration": duration,
            "resolution": resolutionStr,
            "audio": audio,
          },
        },
      );

      final predictionId = response.data['id']?.toString() ?? '';
      String status = response.data['status']?.toString() ?? 'starting';

      // Vidu video üretimi daha uzun sürer — max 5 dakika bekle
      int retryCount = 0;
      const int maxRetries = 100; // ~500s max (5s poll)

      while (status != 'succeeded' &&
          status != 'failed' &&
          status != 'canceled' &&
          retryCount < maxRetries) {
        await Future.delayed(const Duration(seconds: 5));
        final pollResponse = await apiClient.dio.get(
          'predictions/$predictionId',
        );
        status = pollResponse.data['status']?.toString() ?? 'unknown';

        if (status == 'succeeded') {
          final output = pollResponse.data['output'];
          final videoUrl = output is List
              ? output.first?.toString()
              : output?.toString();

          if (videoUrl == null || videoUrl.isEmpty) {
            return const Left(
              ServerFailure(
                'Video generation succeeded but no output URL was returned.',
              ),
            );
          }

          // Video URL'yi Supabase Storage'a persist et
          final persistedUrl = await _persistVideoLocally(
            videoUrl,
            predictionId,
          );

          final video = GeneratedVideo(
            id: predictionId,
            characterId: characterId,
            userId: _currentUserId,
            sourceImageUrl: sourceImageUrl,
            prompt: prompt,
            duration: duration,
            resolution: resolution,
            audio: audio,
            videoUrl: persistedUrl,
            status: 'succeeded',
            createdAt: DateTime.now(),
          );

          return Right(video);
        }

        if (status == 'failed' || status == 'canceled') {
          final error =
              pollResponse.data['error']?.toString() ?? 'Unknown error';
          return Left(ServerFailure('Video generation failed: $error'));
        }

        retryCount++;
      }

      return const Left(
        ServerFailure('Video generation timed out. Please try again.'),
      );
    } on DioException catch (e) {
      return Left(ServerFailure(_mapNetworkError(e)));
    } catch (e) {
      debugPrint('generateVideo error: $e');
      return Left(ServerFailure(e.toString()));
    }
  }

  /// Video dosyasını Supabase Storage'a yükle, başarısızsa remote URL'yi döndür.
  Future<String> _persistVideoLocally(
    String remoteVideoUrl,
    String fileId,
  ) async {
    try {
      final response = await Dio().get<List<int>>(
        remoteVideoUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) return remoteVideoUrl;

      final fileName = '$fileId.mp4';

      try {
        final supabase = Supabase.instance.client;
        // 'videos' bucket'ına yükle
        await supabase.storage
            .from('videos')
            .uploadBinary(
              fileName,
              Uint8List.fromList(bytes),
              fileOptions: const FileOptions(
                contentType: 'video/mp4',
                upsert: true,
              ),
            );
        return supabase.storage.from('videos').getPublicUrl(fileName);
      } catch (e) {
        debugPrint('Video Supabase upload failed, saving locally: $e');
        // Supabase başarısız → lokal kaydet
        final appDirectory = await getApplicationDocumentsDirectory();
        final videosDirectory = Directory(
          '${appDirectory.path}/generated_videos',
        );
        if (!await videosDirectory.exists()) {
          await videosDirectory.create(recursive: true);
        }
        final file = File('${videosDirectory.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      }
    } catch (_) {
      return remoteVideoUrl;
    }
  }

  List<String> _realismBoostersForMode(bool isLooseIdentity) {
    if (!isLooseIdentity) {
      return promptCatalog.generation.realismBoosters;
    }

    // In loose/diversity mode, strip ALL identity-locking phrases and replace
    // with diversity-encouraging realism cues.
    final filtered = promptCatalog.generation.realismBoosters.where((item) {
      final lower = item.toLowerCase();
      return !lower.contains('identity') &&
          !lower.contains('face geometry') &&
          !lower.contains('hairline') &&
          !lower.contains('consistent') &&
          !lower.contains('exact') &&
          !lower.contains('same');
    }).toList();

    filtered.add(
      'Generate a distinct believable adult with natural facial asymmetry, '
      'normal skin texture, real hair flyaways, varied proportions, and a casual social-media presence. '
      'Keep the person attractive in a real-life way, not poreless, doll-like, or over-retouched.',
    );

    return filtered;
  }
}
