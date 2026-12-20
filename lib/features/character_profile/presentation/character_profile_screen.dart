import '../../../core/widgets/gradient_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_image.dart';
import '../../../domain/entities/character.dart';
import '../../../domain/entities/generated_video.dart';
import '../../character_creation/presentation/character_state.dart';
import '../../video/presentation/video_state.dart';

class CharacterProfileScreen extends ConsumerStatefulWidget {
  const CharacterProfileScreen({super.key});

  @override
  ConsumerState<CharacterProfileScreen> createState() =>
      _CharacterProfileScreenState();
}

class _CharacterProfileScreenState
    extends ConsumerState<CharacterProfileScreen> {
  int _selectedTab = 0; // 0 = Photos, 1 = Videos

  Future<void> _openCharacterSwitcher(
    CharacterState state,
  ) async {
    if (state.characters.length < 2) return;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(context.tr('switch_influencer')),
        actions: [
          for (final character in state.characters)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(context).pop();
                ref
                    .read(characterControllerProvider.notifier)
                    .setActiveCharacter(character.id);
              },
              child: Text(character.name),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final characterState = ref.watch(characterControllerProvider);
    final activeCharacter = characterState.characters
        .where((item) => item.id == characterState.activeCharacterId)
        .firstOrNull;
    final images = activeCharacter == null
        ? const []
        : (characterState.characterImages[activeCharacter.id] ?? const []);
    final videoState = ref.watch(videoControllerProvider);
    final videos = activeCharacter == null
        ? const <GeneratedVideo>[]
        : (videoState[activeCharacter.id] ?? const <GeneratedVideo>[])
            .where((v) => v.status != 'pending')
            .toList()
            .reversed
            .toList();

    if (activeCharacter == null) {
      return CupertinoPageScaffold(
        backgroundColor: AppConstants.background(context),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                CupertinoIcons.person_crop_circle_badge_xmark,
                color: CupertinoColors.systemGrey,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('no_character_selected'),
                style: TextStyle(color: AppConstants.textPrimary(context)),
              ),
              const SizedBox(height: 16),
              GradientFilledButton(
                onPressed: () => context.go('/setup'),
                child: Text(context.tr('create_new_influencer')),
              ),
            ],
          ),
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Top bar
            SliverToBoxAdapter(
              child: _buildTopBar(characterState, activeCharacter),
            ),
            // Profile header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: _buildProfileHeader(
                  activeCharacter,
                  images.firstOrNull?.imageUrl,
                  images.length,
                  videos.length,
                ),
              ),
            ),
            // Segmented control
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _selectedTab,
                    backgroundColor: AppConstants.elevatedSurface(context),
                    thumbColor: AppConstants.surface(context),
                    children: {
                      0: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.photo_fill,
                              size: 15,
                              color: _selectedTab == 0
                                  ? AppConstants.primaryColor
                                  : AppConstants.textSecondary(context),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${context.tr('photos')} (${images.length})',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _selectedTab == 0
                                    ? AppConstants.primaryColor
                                    : AppConstants.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      1: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.videocam_fill,
                              size: 15,
                              color: _selectedTab == 1
                                  ? AppConstants.primaryColor
                                  : AppConstants.textSecondary(context),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${context.tr('videos')} (${videos.length})',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _selectedTab == 1
                                    ? AppConstants.primaryColor
                                    : AppConstants.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    },
                    onValueChanged: (val) {
                      if (val != null) setState(() => _selectedTab = val);
                    },
                  ),
                ),
              ),
            ),
            // Content grid
            if (_selectedTab == 0) ...[
              if (images.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          CupertinoIcons.photo_on_rectangle,
                          color: AppConstants.textTertiary(context),
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('no_gallery_content'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppConstants.textSecondary(context),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 3,
                      mainAxisSpacing: 3,
                      childAspectRatio: 0.75,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final image = images[index];
                        final imageUrl = image.imageUrl;
                        final heroTag = 'gallery_$index';
                        return GestureDetector(
                          onTap: () {
                            context.push(
                              '/gallery/detail',
                              extra: {
                                'imageUrls':
                                    images.map((i) => i.imageUrl).toList(),
                                'initialIndex': index,
                                'heroTagPrefix': 'gallery_',
                                'characterId': activeCharacter.id,
                              },
                            );
                          },
                          child: Hero(
                            tag: heroTag,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: AppImage(
                                path: imageUrl,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: images.length,
                    ),
                  ),
                ),
            ] else ...[
              if (videos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          CupertinoIcons.videocam,
                          color: AppConstants.textTertiary(context),
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('no_videos_yet'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppConstants.textSecondary(context),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('create_video_hint'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppConstants.textTertiary(context),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.75,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final video = videos[index];
                        return _buildVideoCard(video);
                      },
                      childCount: videos.length,
                    ),
                  ),
                ),
            ],
            // Bottom button
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: AppConstants.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    onPressed: () => context.go('/setup'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          CupertinoIcons.add_circled_solid,
                          color: AppConstants.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.tr('create_another_influencer'),
                          style: const TextStyle(
                            color: AppConstants.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    CharacterState state,
    Character activeCharacter,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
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
              context.go('/home');
            },
            child: Icon(
              CupertinoIcons.back,
              color: AppConstants.textPrimary(context),
            ),
          ),
          Expanded(
            child: Text(
              context.tr('gallery'),
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (state.characters.length > 1)
            CupertinoButton(
              minimumSize: Size.zero,
              padding: const EdgeInsets.all(8),
              onPressed: () => _openCharacterSwitcher(state),
              child: Icon(
                CupertinoIcons.person_2_fill,
                color: AppConstants.textPrimary(context),
              ),
            ),
          CupertinoButton(
            minimumSize: Size.zero,
            padding: const EdgeInsets.all(8),
            onPressed: () {},
            child: Icon(
              CupertinoIcons.share,
              color: AppConstants.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(
    Character character,
    String? avatarUrl,
    int photoCount,
    int videoCount,
  ) {
    final dna = character.dnaJson;
    final subtitle =
        "${dna['ethnicity'] ?? ''} ${dna['gender'] ?? ''} • ${dna['niche'] ?? dna['vibe'] ?? 'Influencer'}";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppConstants.border(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppConstants.primaryColor.withValues(alpha: 0.4),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: ColoredBox(
                    color: AppConstants.primarySurface(context),
                    child: avatarUrl == null
                        ? const Icon(
                            CupertinoIcons.person_fill,
                            color: AppConstants.primaryColor,
                            size: 30,
                          )
                        : AppImage(path: avatarUrl, fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name & subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      character.name,
                      style: TextStyle(
                        color: AppConstants.textPrimary(context),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppConstants.textSecondary(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Stats row
          Row(
            children: [
              _buildStat(
                icon: CupertinoIcons.photo_fill,
                value: '$photoCount',
                label: context.tr('photos'),
              ),
              Container(
                width: 1,
                height: 28,
                color: AppConstants.border(context),
              ),
              _buildStat(
                icon: CupertinoIcons.videocam_fill,
                value: '$videoCount',
                label: context.tr('videos'),
              ),
              Container(
                width: 1,
                height: 28,
                color: AppConstants.border(context),
              ),
              _buildStat(
                icon: CupertinoIcons.layers_fill,
                value: '${photoCount + videoCount}',
                label: context.tr('total'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: AppConstants.primaryColor,
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: AppConstants.textTertiary(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoCard(GeneratedVideo video) {
    if (video.status == 'processing') return _buildProcessingVideoCard(video);
    if (video.status == 'failed' || video.videoUrl == null) {
      return _buildFailedVideoCard(video);
    }
    return GestureDetector(
      onTap: () => context.push('/gallery/video', extra: video),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Thumbnail
            AppImage(
              path: video.sourceImageUrl,
              fit: BoxFit.cover,
            ),
            // Gradient overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      CupertinoColors.black.withValues(alpha: 0),
                      CupertinoColors.black.withValues(alpha: 0),
                      CupertinoColors.black.withValues(alpha: 0.6),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
            // Play button
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppConstants.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  CupertinoIcons.play_fill,
                  color: CupertinoColors.white,
                  size: 22,
                ),
              ),
            ),
            // Bottom info bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CupertinoColors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${video.duration}s',
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CupertinoColors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${video.resolution}p',
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _videoStatusCard({
    required GeneratedVideo video,
    required Widget center,
    required String label,
    double imageOpacity = 0.45,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: imageOpacity,
              child: AppImage(path: video.sourceImageUrl, fit: BoxFit.cover),
            ),
            ColoredBox(
              color: CupertinoColors.black.withValues(alpha: 0.35),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  center,
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingVideoCard(GeneratedVideo video) {
    return _videoStatusCard(
      video: video,
      center: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          gradient: AppConstants.accentGradient,
          shape: BoxShape.circle,
        ),
        child: const CupertinoActivityIndicator(color: CupertinoColors.white),
      ),
      label: context.tr('video_processing'),
    );
  }

  Widget _buildFailedVideoCard(GeneratedVideo video) {
    return _videoStatusCard(
      video: video,
      imageOpacity: 0.25,
      center: GestureDetector(
        onTap: () => _confirmRemoveVideo(video),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: CupertinoColors.systemRed.withValues(alpha: 0.85),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            CupertinoIcons.xmark,
            color: CupertinoColors.white,
            size: 20,
          ),
        ),
      ),
      label: context.tr('video_failed_refunded'),
      onLongPress: () => _confirmRemoveVideo(video),
    );
  }

  Future<void> _confirmRemoveVideo(GeneratedVideo video) async {
    final remove = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('video_failed_refunded')),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('cancel')),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (remove == true) {
      ref.read(videoControllerProvider.notifier).removeVideo(video.id);
    }
  }
}
