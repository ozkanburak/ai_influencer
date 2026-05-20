import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_image.dart';
import '../../../domain/entities/character.dart';
import '../../character_creation/presentation/character_state.dart';

class CharacterProfileScreen extends ConsumerWidget {
  const CharacterProfileScreen({super.key});

  Future<void> _openCharacterSwitcher(
    BuildContext context,
    WidgetRef ref,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final characterState = ref.watch(characterControllerProvider);
    final activeCharacter = characterState.characters
        .where((item) => item.id == characterState.activeCharacterId)
        .firstOrNull;
    final images = activeCharacter == null
        ? const []
        : (characterState.characterImages[activeCharacter.id] ?? const []);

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
              CupertinoButton.filled(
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
        child: Column(
          children: [
            _buildTopBar(context, ref, characterState, activeCharacter),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  children: [
                    _buildHeader(
                      context,
                      activeCharacter,
                      images.firstOrNull?.imageUrl,
                      images.length,
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: images.isEmpty
                          ? Center(
                              child: Text(
                                context.tr('no_gallery_content'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppConstants.textSecondary(context),
                                  height: 1.5,
                                ),
                              ),
                            )
                          : GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 0.78,
                                  ),
                              itemCount: images.length,
                              itemBuilder: (context, index) {
                                final image = images[index];
                                final imageUrl = image.imageUrl;
                                final heroTag = 'gallery_$index';
                                return GestureDetector(
                                  onTap: () {
                                    context.push(
                                      '/gallery/detail',
                                      extra: {
                                        'imageUrls': images.map((i) => i.imageUrl).toList(),
                                        'initialIndex': index,
                                        'heroTagPrefix': 'gallery_',
                                      },
                                    );
                                  },
                                  child: Hero(
                                    tag: heroTag,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          AppImage(
                                            path: imageUrl,
                                            fit: BoxFit.cover,
                                          ),
                                          Align(
                                            alignment: Alignment.bottomRight,
                                            child: Container(
                                              margin: const EdgeInsets.all(8),
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: AppConstants.overlayColor
                                                    .withValues(alpha: 0.45),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: const Icon(
                                                CupertinoIcons
                                                    .arrow_up_left_arrow_down_right,
                                                size: 14,
                                                color: CupertinoColors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    WidgetRef ref,
    CharacterState state,
    Character activeCharacter,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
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
              '${activeCharacter.name} ${context.tr('gallery')}',
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 32,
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
              onPressed: () => _openCharacterSwitcher(context, ref, state),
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

  Widget _buildHeader(
    BuildContext context,
    Character character,
    String? avatarUrl,
    int count,
  ) {
    final dna = character.dnaJson;
    final subtitle =
        "${dna['ethnicity'] ?? ''} ${dna['gender'] ?? ''} • ${dna['niche'] ?? dna['vibe'] ?? 'Influencer'}";

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppConstants.border(context)),
        boxShadow: AppConstants.cardShadow(context),
      ),
      child: Row(
        children: [
          _avatarWidget(context: context, url: avatarUrl, radius: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  character.name,
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppConstants.textSecondary(context)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count ${context.tr('photos')}',
              style: const TextStyle(
                color: CupertinoColors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarWidget({
    required BuildContext context,
    required String? url,
    required double radius,
  }) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: ClipOval(
        child: ColoredBox(
          color: AppConstants.primarySurface(context),
          child: url == null
              ? const Icon(
                  CupertinoIcons.person_fill,
                  color: AppConstants.primaryColor,
                  size: 28,
                )
              : AppImage(path: url, fit: BoxFit.cover),
        ),
      ),
    );
  }
}
