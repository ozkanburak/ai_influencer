import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/repository_providers.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/media/image_export_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/widgets/app_image.dart';
import '../../character_creation/presentation/character_state.dart';
import '../../video/presentation/video_generation_sheet.dart';
import '../../video/presentation/video_state.dart';

class ImageDetailScreen extends ConsumerStatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final String? heroTagPrefix;
  final String? heroTag;
  final String? characterId;

  const ImageDetailScreen({
    super.key,
    required this.imageUrls,
    this.initialIndex = 0,
    this.heroTagPrefix,
    this.heroTag,
    this.characterId,
  });

  @override
  ConsumerState<ImageDetailScreen> createState() => _ImageDetailScreenState();
}

class _ImageDetailScreenState extends ConsumerState<ImageDetailScreen> {
  final ImageExportService _imageExportService = const ImageExportService();
  bool _isProcessing = false;
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String get currentImageUrl => widget.imageUrls.isNotEmpty ? widget.imageUrls[_currentIndex] : '';
  bool get _isNetworkImage => currentImageUrl.startsWith('http');

  Future<void> _showAlert(String title, String message) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.tr('ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadImage() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final result = await _imageExportService.saveToGallery(currentImageUrl);
      if (!mounted) return;

      switch (result.status) {
        case ImageSaveStatus.saved:
          await _showAlert(
            context.tr('saved'),
            context.tr('image_saved_successfully'),
          );
          break;
        case ImageSaveStatus.permissionDenied:
          await _showExportFallbackAlert(
            result.errorMessage ??
                context.tr('image_save_failed').replaceAll('{error}', ''),
            includeSettings: false,
          );
          break;
        case ImageSaveStatus.permissionPermanentlyDenied:
          await _showExportFallbackAlert(
            context.tr('gallery_permission_denied_permanently'),
            includeSettings: true,
          );
          break;
      }
    } catch (e) {
      if (mounted) {
        await _showAlert(
          context.tr('error'),
          context.tr('image_save_failed').replaceAll('{error}', e.toString()),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _shareImage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      if (_isNetworkImage) {
        final bytes = await _imageExportService.loadImageBytes(currentImageUrl);

        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/shared_image.jpg');
        await file.writeAsBytes(bytes);

        await Share.shareXFiles([
          XFile(file.path),
        ], text: 'Created with InstaGen: AI Influencer');
      } else {
        await Share.shareXFiles([
          XFile(currentImageUrl),
        ], text: 'Created with InstaGen: AI Influencer');
      }
    } catch (e) {
      if (mounted) {
        await _showAlert('Error', 'Failed to share image: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _showExportFallbackAlert(
    String message, {
    required bool includeSettings,
  }) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('notice')),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.tr('cancel')),
          ),
          CupertinoDialogAction(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _shareImage();
            },
            child: const Text('Share'),
          ),
          if (includeSettings)
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: Text(context.tr('settings')),
          ),
        ],
      ),
    );
  }

  bool _isGeneratingVideo = false;

  Widget _buildVideoGenerateButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: GestureDetector(
        onTap: _isGeneratingVideo ? null : _openVideoGenerationSheet,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppConstants.primaryColor,
                AppConstants.primaryColor.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isGeneratingVideo)
                const CupertinoActivityIndicator(
                  color: CupertinoColors.white,
                  radius: 10,
                )
              else ...[
                const Icon(
                  CupertinoIcons.videocam_fill,
                  color: CupertinoColors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  context.tr('create_video_from_image'),
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Mevcut resmin orijinal sceneJson'ını bul.
  Map<String, dynamic> _findSceneJsonForCurrentImage() {
    final charId = widget.characterId ??
        ref.read(characterControllerProvider).activeCharacterId;
    if (charId == null) return {};

    final state = ref.read(characterControllerProvider);
    final images = state.characterImages[charId] ?? [];

    final match = images.where((img) => img.imageUrl == currentImageUrl).firstOrNull;
    if (match == null) return {};

    return match.sceneJson;
  }

  /// Resmin sceneJson bilgilerinden Vidu Q3 Turbo için optimize edilmiş
  /// bir video prompt'u oluştur.
  String _buildOptimizedVideoPrompt(
    Map<String, dynamic> sceneJson,
    String? userPrompt,
  ) {
    // Kullanıcı kendi prompt'unu yazdıysa, onu video-optimize ederek gönder
    if (userPrompt != null && userPrompt.trim().isNotEmpty) {
      final cleaned = userPrompt.trim();
      // Kullanıcı prompt'una hareket/kamera ipuçları ekle (yoksa)
      final hasMotion = cleaned.toLowerCase().contains('move') ||
          cleaned.toLowerCase().contains('walk') ||
          cleaned.toLowerCase().contains('turn') ||
          cleaned.toLowerCase().contains('look') ||
          cleaned.toLowerCase().contains('hareket') ||
          cleaned.toLowerCase().contains('yürü');
      if (hasMotion) return cleaned;
      return '$cleaned. Subtle natural movement, gentle camera drift.';
    }

    // Kullanıcı prompt yazmadı — sceneJson'dan zengin prompt oluştur
    final parts = <String>[];

    final subject = sceneJson['subject']?.toString().trim() ?? '';
    final location = sceneJson['location']?.toString().trim() ?? '';
    final atmosphere = sceneJson['atmosphere']?.toString().trim() ?? '';
    final pose = sceneJson['pose']?.toString().trim() ?? '';
    final expression = sceneJson['expression']?.toString().trim() ?? '';
    final outfit = sceneJson['outfit']?.toString().trim() ?? '';
    final environment = sceneJson['environment']?.toString().trim() ?? '';
    final time = sceneJson['time']?.toString().trim() ?? '';

    // Ana sahne tanımı
    if (subject.isNotEmpty) {
      parts.add(subject);
    }

    // Konum ve ortam
    if (location.isNotEmpty) {
      parts.add('at $location');
    }
    if (environment.isNotEmpty && environment != location) {
      parts.add(environment);
    }

    // Zaman ve atmosfer
    if (time.isNotEmpty) {
      parts.add('during $time');
    }
    if (atmosphere.isNotEmpty) {
      parts.add('with $atmosphere atmosphere');
    }

    // Kıyafet
    if (outfit.isNotEmpty) {
      parts.add('wearing $outfit');
    }

    // Doğal hareket talimatları — video için kritik
    final motionHints = <String>[];

    // Poz ve ifadeye göre hareket öner
    if (pose.isNotEmpty) {
      final poseLower = pose.toLowerCase();
      if (poseLower.contains('sit')) {
        motionHints.add('subtle body sway while sitting');
      } else if (poseLower.contains('walk') || poseLower.contains('stroll')) {
        motionHints.add('walking forward naturally');
      } else if (poseLower.contains('lean')) {
        motionHints.add('slight shifting weight while leaning');
      } else if (poseLower.contains('stand')) {
        motionHints.add('gentle weight shift and subtle head movement');
      } else {
        motionHints.add('subtle natural body movement');
      }
    } else {
      motionHints.add('subtle natural movement');
    }

    if (expression.isNotEmpty) {
      final exprLower = expression.toLowerCase();
      if (exprLower.contains('smile') || exprLower.contains('laugh')) {
        motionHints.add('soft smile forming naturally');
      } else if (exprLower.contains('serious') || exprLower.contains('intense')) {
        motionHints.add('slow deliberate gaze');
      } else {
        motionHints.add('natural facial expression change');
      }
    }

    // Ortama göre çevre hareketi
    if (environment.isNotEmpty || location.isNotEmpty) {
      final envLower = '$environment $location'.toLowerCase();
      if (envLower.contains('wind') || envLower.contains('beach') || envLower.contains('outdoor')) {
        motionHints.add('hair and clothes moving gently in the breeze');
      }
      if (envLower.contains('rain')) {
        motionHints.add('raindrops falling around');
      }
      if (envLower.contains('city') || envLower.contains('street') || envLower.contains('café')) {
        motionHints.add('ambient background activity');
      }
      if (envLower.contains('sunset') || envLower.contains('golden')) {
        motionHints.add('warm light shifting gradually');
      }
    }

    parts.addAll(motionHints);

    // Kamera hareketi — video kalitesini önemli ölçüde artırır
    parts.add('slow cinematic camera drift');

    // Hiçbir bilgi yoksa en basit fallback
    if (parts.isEmpty) {
      return 'Person with gentle natural movement, subtle head turn and body sway, soft ambient lighting, slow cinematic camera drift.';
    }

    return '${parts.join('. ')}.'
        .replaceAll('..', '.')
        .replaceAll('. .', '.');
  }

  Future<void> _openVideoGenerationSheet() async {
    final credits = ref.read(creditServiceProvider);

    // Karakter ID'sini belirle
    final charId = widget.characterId ??
        ref.read(characterControllerProvider).activeCharacterId;

    if (charId == null) {
      await _showAlert('Error', 'No active character found.');
      return;
    }

    // Resmin orijinal sceneJson bilgilerini bul
    final sceneJson = _findSceneJsonForCurrentImage();
    final originalPrompt = sceneJson['subject']?.toString() ?? '';

    final config = await VideoGenerationSheet.show(
      context,
      sourceImageUrl: currentImageUrl,
      defaultPrompt: originalPrompt,
      availableCredits: credits,
    );

    if (config == null || !mounted) return;

    // Kredi kontrolü
    final creditService = ref.read(creditServiceProvider.notifier);
    if (!creditService.hasEnoughCredits(config.creditCost)) {
      if (mounted) context.push('/paywall');
      return;
    }

    setState(() => _isGeneratingVideo = true);

    // Akıllı video prompt oluştur — sceneJson bilgilerini kullanarak
    final videoPrompt = _buildOptimizedVideoPrompt(
      sceneJson,
      config.prompt.isNotEmpty ? config.prompt : null,
    );

    final result = await ref.read(replicateRepositoryProvider).generateVideo(
          characterId: charId,
          sourceImageUrl: currentImageUrl,
          prompt: videoPrompt,
          duration: config.duration,
          resolution: config.resolution,
          audio: config.audio,
        );

    if (!mounted) return;

    result.fold(
      (failure) async {
        setState(() => _isGeneratingVideo = false);
        await _showAlert('Error', failure.message);
      },
      (video) async {
        // Kredi düş
        creditService.consumeCredits(config.creditCost);

        final savedVideo = video.copyWith(creditCost: config.creditCost);

        // Video'yu state'e kaydet (lokal SharedPreferences)
        ref.read(videoControllerProvider.notifier).addVideo(savedVideo);

        // Video metadata'yı Supabase'e de yedekle (arka planda)
        SupabaseService.instance.insertGeneratedVideo(savedVideo);

        setState(() => _isGeneratingVideo = false);

        // Video player ekranına git
        if (mounted) {
          context.push('/gallery/video', extra: video);
        }
      },
    );
  }

  Future<void> _reportImage() async {
    final subject = Uri.encodeComponent(context.tr('report_subject'));
    final body = Uri.encodeComponent(
      context.tr('report_body').replaceAll('{url}', currentImageUrl),
    );
    final mailto = 'mailto:masyersoccer20@gmail.com?subject=$subject&body=$body';
    
    final uri = Uri.tryParse(mailto);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } else {
      if (mounted) {
        await _showAlert(context.tr('error'), context.tr('could_not_open_link'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                            return;
                          }
                          context.go('/gallery');
                        },
                        child: const Icon(
                          CupertinoIcons.clear_circled_solid,
                          color: CupertinoColors.white,
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: _reportImage,
                        child: const Icon(
                          CupertinoIcons.flag,
                          color: CupertinoColors.white,
                        ),
                      ),
                      const Spacer(),
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: _isProcessing ? null : _downloadImage,
                        child: const Icon(
                          CupertinoIcons.arrow_down_circle,
                          color: CupertinoColors.white,
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: _isProcessing ? null : _shareImage,
                        child: const Icon(
                          CupertinoIcons.share,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                // Video oluştur butonu
                _buildVideoGenerateButton(),
                Expanded(
                  child: widget.imageUrls.isEmpty
                      ? const Center(
                          child: Text(
                            'No image selected',
                            style: TextStyle(color: CupertinoColors.systemGrey),
                          ),
                        )
                      : PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            setState(() {
                              _currentIndex = index;
                            });
                          },
                          itemCount: widget.imageUrls.length,
                          itemBuilder: (context, index) {
                            final imageUrl = widget.imageUrls[index];
                            final tag = widget.heroTagPrefix != null 
                                ? '${widget.heroTagPrefix}$index' 
                                : (widget.heroTag ?? imageUrl);
                                
                            return Center(
                              child: Hero(
                                tag: tag,
                                child: InteractiveViewer(
                                  panEnabled: true,
                                  minScale: 0.5,
                                  maxScale: 4.0,
                                  child: AppImage(
                                    path: imageUrl,
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                    placeholder: const CupertinoActivityIndicator(
                                      radius: 16,
                                    ),
                                    errorWidget: const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          CupertinoIcons
                                              .exclamationmark_triangle_fill,
                                          color: CupertinoColors.systemGrey,
                                          size: 40,
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Failed to load image',
                                          style: TextStyle(
                                            color: CupertinoColors.systemGrey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
            if (_isProcessing)
              Container(
                color: CupertinoColors.black.withValues(alpha: 0.5),
                child: const Center(
                  child: CupertinoActivityIndicator(radius: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
