import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/media/image_export_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_image.dart';

class ImageDetailScreen extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final String? heroTagPrefix;
  final String? heroTag;

  const ImageDetailScreen({
    super.key, 
    required this.imageUrls, 
    this.initialIndex = 0,
    this.heroTagPrefix,
    this.heroTag,
  });

  @override
  State<ImageDetailScreen> createState() => _ImageDetailScreenState();
}

class _ImageDetailScreenState extends State<ImageDetailScreen> {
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
