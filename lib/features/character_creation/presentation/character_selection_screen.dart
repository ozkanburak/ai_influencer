import '../../../core/widgets/gradient_button.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/repository_providers.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/prompts/prompt_catalog.dart';
import '../../../core/services/supabase_service.dart';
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
  Timer? _retryCooldownTimer;
  int _retryCooldownSeconds = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_generateInitialCharacters);
  }

  @override
  void dispose() {
    _retryCooldownTimer?.cancel();
    super.dispose();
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

    final random = Random();
    starterScenes.shuffle(random);

    final urls = <String>[];
    String? lastFailureMessage;

    final candidateScenes = starterScenes.take(_maxCandidateCount).toList();

    // Diversity directions randomize FACE STRUCTURE and VIBE only.
    // User-selected traits (hair color, eye color, etc.) are preserved
    // from characterLock — we only vary the bone structure and personality.
    final facePool = [
      'high cheekbones, sharp defined jawline, narrow nose, striking angular features',
      'soft round face, full cheeks, button nose, gentle delicate features',
      'heart-shaped face, pointed chin, wide-set eyes, natural everyday proportions',
      'diamond face, prominent cheekbones, narrow forehead, realistic facial balance',
      'oval face, balanced proportions, soft brow ridge, relaxed natural look',
      'square jaw, strong bone structure, wide-set eyes, believable face geometry',
      'long face, high forehead, elegant straight nose, mature realistic proportions',
      'petite face, small chin, expressive eyes, age-accurate proportions',
    ];
    final vibePool = [
      'confident candid street-photo energy, calm direct gaze',
      'warm approachable girl-next-door charm, bright genuine smile',
      'quiet self-assured presence, relaxed natural expression',
      'fresh sporty energy, realistic post-workout glow',
      'elegant understated city style, poised but casual',
      'playful trendy social-photo mood, carefree attitude',
      'evening restaurant snapshot mood, soft imperfect smile',
      'minimal clean everyday look, effortless but real',
    ];

    facePool.shuffle(random);
    vibePool.shuffle(random);

    for (var i = 0; i < candidateScenes.length; i++) {
      if (urls.length >= _maxCandidateCount) break;
      if (i > 0) {
        // Space out starter requests to reduce GPT Image 2 overload errors.
        await Future.delayed(const Duration(seconds: 2));
      }
      // Each candidate gets a unique face structure + vibe combo.
      // Hair color, eye color, body type etc. come from characterLock.
      final direction =
          '${facePool[i % facePool.length]}, '
          '${vibePool[i % vibePool.length]}';
      final result = await repository.generateScene(
        characterId: 'initial_setup_$i',
        // Initial candidates: loose identity and shuffled starter scenes so
        // the user sees genuinely different candidates before selecting one.
        sceneJson: {
          ...candidateScenes[i],
          'identity_mode': 'loose',
          'diversity_direction': direction,
        },
        characterLock: characterLock,
        seed: random.nextInt(2147483647),
      );
      result.fold((failure) => lastFailureMessage = failure.message, (images) {
        for (final image in images) {
          if (urls.length >= _maxCandidateCount) break;
          urls.add(image.imageUrl);
        }
      });
    }

    if (!mounted) return;
    if (urls.isEmpty) {
      final failureMessage =
          lastFailureMessage ?? context.tr('failed_to_generate_candidates');
      if (_isTransientModelFailure(failureMessage)) {
        _startRetryCooldown();
        unawaited(_showRetryLaterNotice(failureMessage));
      }
      setState(() {
        _isLoading = false;
        _errorMessage = failureMessage;
      });
      return;
    }

    setState(() {
      _generatedUrls = urls;
      _isLoading = false;
    });
  }

  bool _isTransientModelFailure(String message) {
    final lower = message.toLowerCase();
    return lower.contains('overloaded') ||
        lower.contains('high demand') ||
        lower.contains('e003') ||
        lower.contains('timeout') ||
        lower.contains('too long to respond');
  }

  void _startRetryCooldown() {
    _retryCooldownTimer?.cancel();
    setState(() => _retryCooldownSeconds = 30);
    _retryCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _retryCooldownSeconds <= 1) {
        timer.cancel();
        if (mounted) {
          setState(() => _retryCooldownSeconds = 0);
        }
        return;
      }
      setState(() => _retryCooldownSeconds -= 1);
    });
  }

  Future<void> _showRetryLaterNotice(String failureMessage) async {
    final lower = failureMessage.toLowerCase();
    final message =
        lower.contains('timeout') || lower.contains('too long to respond')
        ? 'GPT Image 2 is responding too slowly right now. Please wait 30 seconds and try again.'
        : 'GPT Image 2 is busy right now. Please wait 30 seconds and try again.';

    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('notice')),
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

  Future<void> _onApprove() async {
    if (_selectedIndex == null || _selectedIndex! >= _generatedUrls.length) {
      return;
    }

    final creditService = ref.read(creditServiceProvider.notifier);
    if (!creditService.hasEnoughCredits(30)) {
      context.push('/paywall');
      return;
    }

    // Krediyi sadece BİR KERE kes
    if (!creditService.consumeCredits(30)) {
      context.push('/paywall');
      return;
    }

    final userId =
        await SupabaseService.instance.ensureAuthenticated() ??
        SupabaseService.instance.currentUserId ??
        'offline_user';

    final selectedImageUrl = _generatedUrls[_selectedIndex!];
    final character = Character(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      name: widget.dnaJson['name'] ?? 'InstaGen: AI Influencer',
      dnaJson: widget.dnaJson['character_lock'] ?? {},
      referenceImageUrl: selectedImageUrl,
      createdAt: DateTime.now(),
    );

    ref
        .read(characterControllerProvider.notifier)
        .addCharacter(character, selectedImageUrl);

    if (!mounted) return;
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
            GradientFilledButton(
              onPressed: _retryCooldownSeconds > 0
                  ? null
                  : _generateInitialCharacters,
              child: Text(
                _retryCooldownSeconds > 0
                    ? '${context.tr('try_again')} (${_retryCooldownSeconds}s)'
                    : context.tr('try_again'),
              ),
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
            child: GradientFilledButton(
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
