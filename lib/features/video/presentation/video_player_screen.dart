import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/image_export_service.dart';
import '../../../domain/entities/generated_video.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.video,
  });

  final GeneratedVideo video;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    final videoUrl = widget.video.videoUrl;
    if (videoUrl == null || videoUrl.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    try {
      final uri = Uri.tryParse(videoUrl);
      final isRemote =
          uri != null && (uri.scheme == 'http' || uri.scheme == 'https');

      if (isRemote) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      } else {
        _controller = VideoPlayerController.file(File(videoUrl));
      }

      await _controller.initialize();
      _controller.setLooping(true);
      await _controller.play();

      if (mounted) {
        setState(() => _isInitialized = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  void dispose() {
    if (_isInitialized) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<void> _shareVideo() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final videoUrl = widget.video.videoUrl;
      if (videoUrl == null) return;

      final uri = Uri.tryParse(videoUrl);
      final isRemote =
          uri != null && (uri.scheme == 'http' || uri.scheme == 'https');

      if (isRemote) {
        // İndir ve paylaş
        final response = await Dio().get<List<int>>(
          videoUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = response.data;
        if (bytes != null) {
          final tempDir = await getTemporaryDirectory();
          final file = File('${tempDir.path}/shared_video.mp4');
          await file.writeAsBytes(bytes);
          await Share.shareXFiles(
            [XFile(file.path)],
            text: 'Created with InstaGen: AI Influencer',
          );
        }
      } else {
        await Share.shareXFiles(
          [XFile(videoUrl)],
          text: 'Created with InstaGen: AI Influencer',
        );
      }
    } catch (_) {
      // Silent fail
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _downloadVideo() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final videoUrl = widget.video.videoUrl;
      if (videoUrl == null) return;

      final exportService = const ImageExportService();
      final result = await exportService.saveVideoToGallery(videoUrl);

      if (!mounted) return;

      if (result) {
        await _showAlert(
          context.tr('saved'),
          context.tr('video_saved_successfully'),
        );
      } else {
        await _showAlert(
          context.tr('error'),
          context.tr('video_save_failed'),
        );
      }
    } catch (e) {
      if (mounted) {
        await _showAlert(context.tr('error'), e.toString());
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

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

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Top bar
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
                          } else {
                            context.go('/gallery');
                          }
                        },
                        child: const Icon(
                          CupertinoIcons.clear_circled_solid,
                          color: CupertinoColors.white,
                        ),
                      ),
                      const Spacer(),
                      // Video bilgisi
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: CupertinoColors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${widget.video.duration}s · ${widget.video.resolution}p',
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: _isProcessing ? null : _downloadVideo,
                        child: const Icon(
                          CupertinoIcons.arrow_down_circle,
                          color: CupertinoColors.white,
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.all(8),
                        onPressed: _isProcessing ? null : _shareVideo,
                        child: const Icon(
                          CupertinoIcons.share,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                // Video player
                Expanded(
                  child: _buildVideoContent(),
                ),
                // Play/Pause kontrolleri
                if (_isInitialized) _buildControls(),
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

  Widget _buildVideoContent() {
    if (_hasError) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: CupertinoColors.systemGrey,
              size: 40,
            ),
            SizedBox(height: 8),
            Text(
              'Failed to load video',
              style: TextStyle(color: CupertinoColors.systemGrey),
            ),
          ],
        ),
      );
    }

    if (!_isInitialized) {
      return const Center(
        child: CupertinoActivityIndicator(radius: 16),
      );
    }

    return Center(
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: VideoPlayer(_controller),
      ),
    );
  }

  Widget _buildControls() {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _controller,
      builder: (context, value, child) {
        final position = value.position;
        final duration = value.duration;
        final isPlaying = value.isPlaying;

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              // Progress bar
              CupertinoSlider(
                value: duration.inMilliseconds > 0
                    ? position.inMilliseconds / duration.inMilliseconds
                    : 0,
                min: 0,
                max: 1,
                activeColor: AppConstants.primaryColor,
                onChanged: (v) {
                  _controller.seekTo(
                    Duration(
                      milliseconds: (v * duration.inMilliseconds).toInt(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              // Zaman + play/pause
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatDuration(position),
                    style: const TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minSize: 44,
                    onPressed: () {
                      if (isPlaying) {
                        _controller.pause();
                      } else {
                        _controller.play();
                      }
                    },
                    child: Icon(
                      isPlaying
                          ? CupertinoIcons.pause_circle_fill
                          : CupertinoIcons.play_circle_fill,
                      color: CupertinoColors.white,
                      size: 44,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDuration(duration),
                    style: const TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

