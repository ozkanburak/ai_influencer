import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import '../../video/application/video_job_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/billing/credit_service.dart';
import '../../../core/media/image_export_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../character_creation/presentation/character_state.dart';
import '../../video/presentation/video_generation_sheet.dart';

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
      // Hareket şablonu + başlangıç karesine bağlılık talimatı.
      return '${userPrompt.trim()}. '
          'The video starts from the provided image: keep exactly the same '
          'person, face, hairstyle, outfit and setting throughout. Only add '
          'natural, realistic motion. No face morphing, no extra people, '
          'steady realistic smartphone-video look.';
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

    // Prompt: seçilen hareket şablonu + sahne bilgisi
    final videoPrompt = _buildOptimizedVideoPrompt(
      sceneJson,
      config.prompt.isNotEmpty ? config.prompt : null,
    );

    // Arka planda başlat: ekrandan çıkılsa da iş sürer, kredi baştan ayrılır,
    // başarısız olursa iade edilir.
    final jobId = ref.read(videoJobServiceProvider).start(
      characterId: charId,
      sourceImageUrl: currentImageUrl,
      prompt: videoPrompt,
      duration: config.duration,
      resolution: config.resolution,
      audio: config.audio,
      creditCost: config.creditCost,
    );

    if (!mounted) return;
    if (jobId == null) {
      context.push('/paywall');
      return;
    }

    final goToGallery = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('vm_started_title')),
        content: Text(context.tr('vm_started_body')),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('ok')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('go_to_gallery')),
          ),
        ],
      ),
    );
    if (goToGallery == true && mounted) {
      context.go('/gallery');
    }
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

  // ─────────────────────────────────────────────
  // UI (v1.1): tam ekran görsel, üstte cam butonlar, altta aksiyon çubuğu
  // ─────────────────────────────────────────────

  void _close() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/gallery');
  }

  Future<void> _openMoreMenu() async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              _reportImage();
            },
            child: Text(context.tr('report_content')),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
  }

  Widget _glassButton({
    required IconData icon,
    required VoidCallback? onTap,
    double size = 44,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: CupertinoColors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: CupertinoColors.white.withValues(alpha: 0.18),
                width: 0.5,
              ),
            ),
            child: Icon(
              icon,
              color: CupertinoColors.white.withValues(
                alpha: onTap == null ? 0.4 : 1,
              ),
              size: size * 0.45,
            ),
          ),
        ),
      ),
    );
  }

  Widget _labeledGlassButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _glassButton(icon: icon, onTap: onTap, size: 52),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: CupertinoColors.white.withValues(alpha: 0.85),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final hasMultiple = widget.imageUrls.length > 1;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Görsel(ler)
          if (widget.imageUrls.isEmpty)
            const Center(
              child: Icon(
                CupertinoIcons.photo,
                color: CupertinoColors.systemGrey,
                size: 40,
              ),
            )
          else
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemCount: widget.imageUrls.length,
              itemBuilder: (context, index) {
                final imageUrl = widget.imageUrls[index];
                final tag = widget.heroTagPrefix != null
                    ? '${widget.heroTagPrefix}$index'
                    : (widget.heroTag ?? imageUrl);
                return Hero(
                  tag: tag,
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: AppImage(
                      path: imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: const Center(
                        child: CupertinoActivityIndicator(radius: 14),
                      ),
                      errorWidget: const Center(
                        child: Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          color: CupertinoColors.systemGrey,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

          // Üst karartma + butonlar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: topInset + 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      CupertinoColors.black.withValues(alpha: 0.55),
                      CupertinoColors.black.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: topInset + 8,
            left: 16,
            right: 16,
            child: Row(
              children: [
                _glassButton(icon: CupertinoIcons.xmark, onTap: _close),
                const Spacer(),
                if (hasMultiple)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        color: CupertinoColors.white.withValues(alpha: 0.14),
                        child: Text(
                          '${_currentIndex + 1} / ${widget.imageUrls.length}',
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                _glassButton(
                  icon: CupertinoIcons.ellipsis,
                  onTap: _openMoreMenu,
                ),
              ],
            ),
          ),

          // Alt karartma + aksiyon çubuğu
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    CupertinoColors.black.withValues(alpha: 0),
                    CupertinoColors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _labeledGlassButton(
                    icon: CupertinoIcons.arrow_down_to_line,
                    label: context.tr('detail_save'),
                    onTap: _isProcessing ? null : _downloadImage,
                  ),
                  const SizedBox(width: 14),
                  _labeledGlassButton(
                    icon: CupertinoIcons.share,
                    label: context.tr('detail_share'),
                    onTap: _isProcessing ? null : _shareImage,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 0),
                      child: GradientButton(
                        label: context.tr('detail_animate'),
                        icon: CupertinoIcons.videocam_fill,
                        height: 52,
                        onPressed: widget.imageUrls.isEmpty
                            ? null
                            : _openVideoGenerationSheet,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: CupertinoColors.black.withValues(alpha: 0.5),
              child: const Center(
                child: CupertinoActivityIndicator(
                  radius: 16,
                  color: CupertinoColors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
