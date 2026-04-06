import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/repository_providers.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/prompts/prompt_catalog.dart';
import '../../../core/widgets/app_image.dart';
import '../../../domain/entities/character.dart';
import './character_state.dart';

class CharacterSelectionScreen extends ConsumerStatefulWidget {
  const CharacterSelectionScreen({super.key, required this.dnaJson});

  final Map<String, dynamic> dnaJson;

  @override
  ConsumerState<CharacterSelectionScreen> createState() =>
      _CharacterSelectionScreenState();
}

class _CharacterSelectionScreenState
    extends ConsumerState<CharacterSelectionScreen> {
  static const int _maxCandidateCount = 2;
  bool _isLoading = true;
  int? _selectedIndex;
  String? _errorMessage;
  List<String> _generatedUrls = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_generateInitialCharacters);
  }

  Future<void> _generateInitialCharacters() async {
    if (!mounted) return;
    final characterLock = widget.dnaJson['character_lock'];
    if (characterLock is! Map<String, dynamic>) {
      setState(() {
        _isLoading = false;
        _errorMessage = context.tr('character_data_missing');
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedIndex = null;
    });

    final repository = ref.read(replicateRepositoryProvider);
    final catalog = ref.read(promptCatalogProvider);
    final starterScenes = catalog.starterScenes.map((template) {
      return <String, dynamic>{
        'subject': template.subject,
        ...template.scene,
        'environment': template.scene['location'] ?? '',
        'style': catalog.generation.defaultStyle,
        'style_hints': template.styleHints,
        'meta': Map<String, dynamic>.from(catalog.generation.metaDefaults),
      };
    }).toList();

    final urls = <String>[];
    String? lastFailureMessage;
    final random = Random();

    for (var i = 0; i < starterScenes.length; i++) {
      if (urls.length >= _maxCandidateCount) break;
      if (i > 0) {
        // Space out requests to reduce 429 rate limit pressure.
        await Future.delayed(const Duration(milliseconds: 1200));
      }
      final result = await repository.generateScene(
        characterId: 'initial_setup_$i',
        // Initial candidates: loose identity + random seed so each render
        // explores a distinct face within the DNA constraints.
        sceneJson: {...starterScenes[i], 'identity_mode': 'loose'},
        characterLock: characterLock,
        seed: random.nextInt(2147483647),
      );
      result.fold(
        (failure) => lastFailureMessage = failure.message,
        (images) {
          for (final image in images) {
            if (urls.length >= _maxCandidateCount) break;
            urls.add(image.imageUrl);
          }
        },
      );
    }

    if (!mounted) return;
    if (urls.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            lastFailureMessage ?? context.tr('failed_to_generate_candidates');
      });
      return;
    }

    setState(() {
      _generatedUrls = urls;
      _isLoading = false;
    });
  }

  void _onApprove() {
    if (_selectedIndex == null || _selectedIndex! >= _generatedUrls.length) {
      return;
    }

    final selectedImageUrl = _generatedUrls[_selectedIndex!];
    final character = Character(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'current_user',
      name: widget.dnaJson['name'] ?? 'InstaGen: AI Influencer',
      dnaJson: widget.dnaJson['character_lock'] ?? {},
      referenceImageUrl: selectedImageUrl,
      createdAt: DateTime.now(),
    );

    ref
        .read(characterControllerProvider.notifier)
        .addCharacter(character, selectedImageUrl);

    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: _isLoading
                  ? _buildLoading()
                  : _errorMessage != null
                  ? _buildError()
                  : _buildSelectionGrid(),
            ),
            if (!_isLoading && _errorMessage == null) _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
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
              context.go('/setup');
            },
            child: Icon(
              CupertinoIcons.back,
              color: AppConstants.textPrimary(context),
            ),
          ),
          Expanded(
            child: Text(
              context.tr('choose_your_influencer'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isLoading && _errorMessage == null)
            CupertinoButton(
              minimumSize: Size.zero,
              padding: const EdgeInsets.all(8),
              onPressed: _generateInitialCharacters,
              child: Icon(
                CupertinoIcons.refresh,
                color: AppConstants.textPrimary(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CupertinoActivityIndicator(radius: 15),
          const SizedBox(height: 20),
          Text(
            context.tr('generating_character_candidates'),
            style: TextStyle(
              color: AppConstants.textPrimary(context),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('creating_realistic_references'),
            style: TextStyle(color: AppConstants.textSecondary(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              size: 46,
              color: CupertinoColors.systemRed,
            ),
            const SizedBox(height: 14),
            Text(
              _errorMessage ?? context.tr('failed_to_generate_candidates'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            CupertinoButton.filled(
              onPressed: _generateInitialCharacters,
              child: Text(context.tr('try_again')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: _generatedUrls.length,
      itemBuilder: (context, index) {
        final selected = index == _selectedIndex;
        final imageUrl = _generatedUrls[index];

        return GestureDetector(
          onTap: () => setState(() => _selectedIndex = index),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? AppConstants.primaryColor
                    : AppConstants.borderColor,
                width: selected ? 2 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(path: imageUrl, fit: BoxFit.cover),
                  if (selected)
                    Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        margin: const EdgeInsets.all(10),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Icon(
                          CupertinoIcons.check_mark,
                          color: CupertinoColors.white,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: CupertinoButton.filled(
              onPressed: _selectedIndex == null ? null : _onApprove,
              child: Text(context.tr('approve_start')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: AppConstants.surfaceColor,
              onPressed: _generateInitialCharacters,
              child: Text(
                context.tr('regenerate_candidates'),
                style: const TextStyle(color: AppConstants.primaryColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
