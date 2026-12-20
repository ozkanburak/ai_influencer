import 'dart:io';

import 'package:flutter/cupertino.dart';
import '../../video/application/video_job_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/repository_providers.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/billing/image_credit_calculator.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/media/image_export_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/prompts/prompt_catalog.dart';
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
  // UI (v1.1, seçenek B): fotoğraf kartı + sahne bilgisi + aksiyonlar
  // ─────────────────────────────────────────────

  bool _isRegenerating = false;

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

  ImageGenerationQuality _qualityOf(Map<String, dynamic> scene) {
    final raw = scene['generation_quality']?.toString().toLowerCase() ?? '';
    return ImageGenerationQuality.values
            .where((q) => q.apiValue == raw)
            .firstOrNull ??
        ImageGenerationQuality.low;
  }

  String? _aspectOf(Map<String, dynamic> scene) {
    final meta = scene['meta'];
    final value = meta is Map ? meta['aspect_ratio'] : scene['aspect_ratio'];
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  /// Kullanıcıya gösterilecek sahne adı: şablon/fikir başlığı (uygulama
  /// dilinde) ya da kullanıcının kendi yazdığı metin.
  String _sceneLabel(Map<String, dynamic> scene) {
    final lang = context.l10n.locale.languageCode;
    final catalog = ref.read(promptCatalogProvider);
    final template = catalog.promptTemplateById(
      scene['prompt_template_id']?.toString(),
    );
    if (template != null) return template.titleFor(lang);
    final angleTitle = scene['content_angle']?.toString();
    if (angleTitle != null) {
      final angle = catalog.contentAngles
          .where((a) => a.title == angleTitle)
          .firstOrNull;
      if (angle != null) return angle.titleFor(lang);
    }
    return scene['subject']?.toString().trim() ?? '';
  }

  Future<void> _regenerate() async {
    if (_isRegenerating) return;
    final controller = ref.read(characterControllerProvider.notifier);
    final state = ref.read(characterControllerProvider);
    final charId = widget.characterId ?? state.activeCharacterId;
    final character = state.characters
        .where((c) => c.id == charId)
        .firstOrNull;
    final scene = _findSceneJsonForCurrentImage();
    if (character == null || scene.isEmpty) {
      await _showAlert(
        context.tr('notice'),
        context.tr('detail_regen_unavailable'),
      );
      return;
    }

    final quality = _qualityOf(scene);
    final credits = ref.read(creditServiceProvider.notifier);
    if (!credits.hasEnoughCredits(quality.creditCost)) {
      context.push('/paywall');
      return;
    }

    setState(() => _isRegenerating = true);
    final dna = Map<String, dynamic>.from(character.dnaJson);
    final lock = dna['character_lock'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(dna['character_lock'] as Map)
        : dna;

    final result = await ref
        .read(replicateRepositoryProvider)
        .generateScene(
          characterId: character.id,
          sceneJson: Map<String, dynamic>.from(scene),
          characterLock: lock,
          quality: quality.apiValue,
        );

    if (!mounted) return;
    setState(() => _isRegenerating = false);

    await result.fold(
      (failure) => _showAlert(context.tr('error'), failure.message),
      (images) async {
        if (images.isEmpty) return;
        if (state.activeCharacterId != character.id) {
          controller.setActiveCharacter(character.id);
        }
        for (final image in images) {
          controller.addImageToActiveCharacter(image);
        }
        credits.consumeCredits(quality.creditCost);
        if (!mounted) return;
        context.pushReplacement(
          '/gallery/detail',
          extra: {
            'imageUrl': images.first.imageUrl,
            'characterId': character.id,
          },
        );
      },
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: CupertinoColors.white.withValues(alpha: 0.85),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: AppConstants.immersiveSurface,
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
            border: Border.all(color: AppConstants.immersiveBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              loading
                  ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                  : Icon(
                      icon,
                      size: 20,
                      color: CupertinoColors.white.withValues(
                        alpha: onTap == null ? 0.4 : 1,
                      ),
                    ),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: CupertinoColors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scene = _findSceneJsonForCurrentImage();
    final hasScene = scene.isNotEmpty;
    final sceneLabel = hasScene ? _sceneLabel(scene) : '';
    final quality = _qualityOf(scene);
    final aspect = _aspectOf(scene);
    final busy = _isProcessing || _isRegenerating;

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.immersiveBackground,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                // Üst bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  child: Row(
                    children: [
                      CupertinoButton(
                        padding: const EdgeInsets.all(10),
                        minimumSize: const Size(44, 44),
                        onPressed: _close,
                        child: const Icon(
                          CupertinoIcons.xmark,
                          color: CupertinoColors.white,
                          size: 22,
                        ),
                      ),
                      const Spacer(),
                      if (widget.imageUrls.length > 1)
                        Text(
                          '${_currentIndex + 1} / ${widget.imageUrls.length}',
                          style: TextStyle(
                            color: CupertinoColors.white.withValues(alpha: 0.7),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const Spacer(),
                      CupertinoButton(
                        padding: const EdgeInsets.all(10),
                        minimumSize: const Size(44, 44),
                        onPressed: _openMoreMenu,
                        child: const Icon(
                          CupertinoIcons.ellipsis,
                          color: CupertinoColors.white,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),

                // Fotoğraf kartı
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppConstants.radiusL),
                      child: ColoredBox(
                        color: AppConstants.immersiveSurface,
                        child: widget.imageUrls.isEmpty
                            ? const Center(
                                child: Icon(
                                  CupertinoIcons.photo,
                                  color: CupertinoColors.systemGrey,
                                  size: 40,
                                ),
                              )
                            : PageView.builder(
                                controller: _pageController,
                                onPageChanged: (i) =>
                                    setState(() => _currentIndex = i),
                                itemCount: widget.imageUrls.length,
                                itemBuilder: (context, index) {
                                  final url = widget.imageUrls[index];
                                  final tag = widget.heroTagPrefix != null
                                      ? '${widget.heroTagPrefix}$index'
                                      : (widget.heroTag ?? url);
                                  return Hero(
                                    tag: tag,
                                    child: InteractiveViewer(
                                      minScale: 1,
                                      maxScale: 4,
                                      child: AppImage(
                                        path: url,
                                        fit: BoxFit.contain,
                                        width: double.infinity,
                                        height: double.infinity,
                                        placeholder: const Center(
                                          child: CupertinoActivityIndicator(
                                            radius: 14,
                                          ),
                                        ),
                                        errorWidget: const Center(
                                          child: Icon(
                                            CupertinoIcons
                                                .exclamationmark_triangle_fill,
                                            color: CupertinoColors.systemGrey,
                                            size: 36,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
                ),

                // Bilgi + aksiyonlar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasScene)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppConstants.immersiveSurface,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusM,
                            ),
                            border: Border.all(
                              color: AppConstants.immersiveBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('detail_scene'),
                                style: TextStyle(
                                  color: CupertinoColors.white.withValues(
                                    alpha: 0.5,
                                  ),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (sceneLabel.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  sceneLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: CupertinoColors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _chip(context.tr(quality.labelKey)),
                                  if (aspect != null) _chip(aspect),
                                ],
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _actionButton(
                            icon: CupertinoIcons.arrow_down_to_line,
                            label: context.tr('detail_save'),
                            onTap: busy ? null : _downloadImage,
                          ),
                          const SizedBox(width: 8),
                          _actionButton(
                            icon: CupertinoIcons.share,
                            label: context.tr('detail_share'),
                            onTap: busy ? null : _shareImage,
                          ),
                          const SizedBox(width: 8),
                          _actionButton(
                            icon: CupertinoIcons.arrow_2_circlepath,
                            label:
                                '${context.tr('detail_regenerate')} · ${quality.creditCost}',
                            loading: _isRegenerating,
                            onTap: busy || !hasScene ? null : _regenerate,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GradientButton(
                        label: context.tr('detail_animate'),
                        icon: CupertinoIcons.videocam_fill,
                        height: 52,
                        onPressed: widget.imageUrls.isEmpty || busy
                            ? null
                            : _openVideoGenerationSheet,
                      ),
                    ],
                  ),
                ),
              ],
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
      ),
    );
  }
}
