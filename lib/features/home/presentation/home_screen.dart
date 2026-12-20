import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/repository_providers.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/billing/image_credit_calculator.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/prompts/prompt_catalog.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../domain/entities/character.dart';
import '../../character_creation/presentation/character_state.dart';
import 'prompt_library_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _atmosphereController = TextEditingController();
  final TextEditingController _poseController = TextEditingController();
  final TextEditingController _expressionController = TextEditingController();
  final TextEditingController _outfitController = TextEditingController();

  final FocusNode _promptFocusNode = FocusNode();
  final FocusNode _locationFocusNode = FocusNode();
  final FocusNode _timeFocusNode = FocusNode();
  final FocusNode _atmosphereFocusNode = FocusNode();
  final FocusNode _poseFocusNode = FocusNode();
  final FocusNode _expressionFocusNode = FocusNode();
  final FocusNode _outfitFocusNode = FocusNode();

  bool _isGenerating = false;
  String? _selectedPresetId;
  String? _selectedContentAngleId;
  ImageGenerationQuality _selectedImageQuality = ImageGenerationQuality.low;

  int get _imageCreditCost =>
      ImageCreditCalculator.calculate(_selectedImageQuality);

  @override
  void dispose() {
    _promptController.dispose();
    _locationController.dispose();
    _timeController.dispose();
    _atmosphereController.dispose();
    _poseController.dispose();
    _expressionController.dispose();
    _outfitController.dispose();
    _promptFocusNode.dispose();
    _locationFocusNode.dispose();
    _timeFocusNode.dispose();
    _atmosphereFocusNode.dispose();
    _poseFocusNode.dispose();
    _expressionFocusNode.dispose();
    _outfitFocusNode.dispose();
    super.dispose();
  }

  Character? _activeCharacter(CharacterState state) {
    return state.characters
        .where((item) => item.id == state.activeCharacterId)
        .firstOrNull;
  }

  List<dynamic> _activeImages(
    CharacterState state,
    Character? activeCharacter,
  ) {
    if (activeCharacter == null) return const [];
    return state.characterImages[activeCharacter.id] ?? const [];
  }

  Map<String, TextEditingController> get _sceneControllers => {
    'location': _locationController,
    'time': _timeController,
    'atmosphere': _atmosphereController,
    'pose': _poseController,
    'expression': _expressionController,
    'outfit': _outfitController,
  };

  Map<String, FocusNode> get _sceneFocusNodes => {
    'location': _locationFocusNode,
    'time': _timeFocusNode,
    'atmosphere': _atmosphereFocusNode,
    'pose': _poseFocusNode,
    'expression': _expressionFocusNode,
    'outfit': _outfitFocusNode,
  };

  /// Sahne alanı değeri: kullanıcının yazdığı → seçili şablon → hızlı fikir →
  /// katalog varsayılanı. Şablon metinleri (İngilizce, modele yönelik) artık
  /// alanlara yazılmıyor; sadece üretimde kullanılıyor.
  String _valueOrCatalogDefault(PromptCatalog catalog, String fieldId) {
    final typed = _sceneControllers[fieldId]?.text.trim() ?? '';
    if (typed.isNotEmpty) return typed;
    final fromPreset = _activePreset(catalog)?.scene[fieldId]?.trim() ?? '';
    if (fromPreset.isNotEmpty) return fromPreset;
    final fromAngle = _activeContentAngle(catalog)?.scene[fieldId]?.trim() ?? '';
    if (fromAngle.isNotEmpty) return fromAngle;
    return catalog.fieldById(fieldId).defaultValue;
  }

  /// Modele gidecek ana cümle: şablon/fikir konusu + kullanıcının notu.
  String _composeSubject(PromptCatalog catalog) {
    final typed = _promptController.text.trim();
    final base =
        _activePreset(catalog)?.subject.trim() ??
        _activeContentAngle(catalog)?.subject.trim() ??
        '';
    if (base.isEmpty) return typed;
    if (typed.isEmpty) return base;
    return '$base. $typed';
  }


  PromptSceneTemplate? _activePreset(PromptCatalog catalog) {
    return catalog.promptTemplateById(_selectedPresetId);
  }

  PromptContentTemplate? _activeContentAngle(PromptCatalog catalog) {
    return catalog.contentTemplateById(_selectedContentAngleId);
  }

  List<String> _activeStyleHints(PromptCatalog catalog) {
    final hints = <String>{
      ...?_activePreset(catalog)?.styleHints,
      ...?_activeContentAngle(catalog)?.styleHints,
    };
    return hints.toList();
  }

  void _applyPromptTemplate(PromptSceneTemplate template) {
    setState(() {
      _selectedPresetId = template.id;
      _selectedContentAngleId = null;
    });
  }

  void _applyContentAngle(PromptContentTemplate template) {
    setState(() {
      final deselect = _selectedContentAngleId == template.id;
      _selectedContentAngleId = deselect ? null : template.id;
      if (!deselect) _selectedPresetId = null;
    });
  }

  void _clearSelections() {
    setState(() {
      _selectedPresetId = null;
      _selectedContentAngleId = null;
    });
  }

  Future<void> _showMessage(String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(context.tr('notice')),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _openCharacterSwitcher(CharacterState state) async {
    if (state.characters.length < 2) return;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(context.tr('switch_influencer')),
        actions: [
          for (final character in state.characters)
            _buildCharacterSwitcherRow(ctx, character),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
  }

  Widget _buildCharacterSwitcherRow(BuildContext ctx, Character character) {
    return Container(
      color: CupertinoColors.systemBackground.resolveFrom(ctx),
      child: Row(
        children: [
          // Character name — tap to switch
          Expanded(
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: () {
                Navigator.of(ctx).pop();
                ref
                    .read(characterControllerProvider.notifier)
                    .setActiveCharacter(character.id);
              },
              child: Text(
                character.name,
                style: TextStyle(
                  color: CupertinoColors.systemBlue.resolveFrom(ctx),
                  fontSize: 20,
                ),
              ),
            ),
          ),
          // Trash icon — tap to delete
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onPressed: () {
              Navigator.of(ctx).pop();
              _confirmDeleteCharacter(character.id, character.name);
            },
            child: const Icon(
              CupertinoIcons.trash,
              color: CupertinoColors.destructiveRed,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteCharacter(String id, String name) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('delete_character')),
        content: Text(
          context.tr('delete_character_confirm').replaceAll('{name}', name),
        ),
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

    if (confirmed == true) {
      ref.read(characterControllerProvider.notifier).deleteCharacter(id);
    }
  }

  Future<void> _generateFromPrompt(PromptCatalog catalog) async {
    final state = ref.read(characterControllerProvider);
    final activeCharacter = _activeCharacter(state);
    if (activeCharacter == null) {
      await _showMessage(context.tr('create_or_select_influencer'));
      return;
    }

    final prompt = _composeSubject(catalog);
    if (prompt.isEmpty) {
      await _showMessage(context.tr('write_prompt_first'));
      return;
    }

    final creditCost = _imageCreditCost;
    final creditService = ref.read(creditServiceProvider.notifier);
    if (!creditService.hasEnoughCredits(creditCost)) {
      if (mounted) context.push('/paywall');
      return;
    }

    setState(() => _isGenerating = true);

    final location = _valueOrCatalogDefault(catalog, 'location');
    final time = _valueOrCatalogDefault(catalog, 'time');
    final atmosphere = _valueOrCatalogDefault(catalog, 'atmosphere');
    final pose = _valueOrCatalogDefault(catalog, 'pose');
    final expression = _valueOrCatalogDefault(catalog, 'expression');
    final outfit = _valueOrCatalogDefault(catalog, 'outfit');
    final contentAngle = _activeContentAngle(catalog);
    final styleHints = _activeStyleHints(catalog);

    // source_mode kontrolü: user_face ise referans fotoğrafa daha fazla ağırlık ver
    final isUserFace = activeCharacter.dnaJson['source_mode'] == 'user_face';

    final sceneJson = {
      'subject': prompt,
      'location': location,
      'time': time,
      'atmosphere': atmosphere,
      'pose': pose,
      'expression': expression,
      'outfit': outfit,
      'environment': location,
      'style': catalog.generation.defaultStyle,
      'style_hints': styleHints,
      if (_selectedPresetId != null) 'prompt_template_id': _selectedPresetId,
      if (contentAngle != null) 'content_angle': contentAngle.title,
      if (contentAngle != null) 'content_text_prompt': contentAngle.textPrompt,
      'identity_mode': 'strict',
      if (activeCharacter.referenceImageUrl != null)
        'reference_image_url': activeCharacter.referenceImageUrl,
      if (isUserFace) 'source_mode': 'user_face',
      'generation_quality': _selectedImageQuality.apiValue,
      'meta': Map<String, dynamic>.from(catalog.generation.metaDefaults),
    };

    // character_lock wrapper varsa onu kullan, yoksa düz dnaJson'ı gönder
    final dna = Map<String, dynamic>.from(activeCharacter.dnaJson);
    final characterLock = dna['character_lock'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(dna['character_lock'] as Map)
        : dna;

    final result = await ref
        .read(replicateRepositoryProvider)
        .generateScene(
          characterId: activeCharacter.id,
          sceneJson: sceneJson,
          characterLock: characterLock,
          quality: _selectedImageQuality.apiValue,
        );

    if (!mounted) return;

    result.fold(
      (failure) async {
        await _showMessage('Generation failed: ${failure.message}');
      },
      (images) async {
        if (images.isEmpty) {
          await _showMessage('Generation failed: No image was returned.');
          return;
        }

        for (final image in images) {
          ref
              .read(characterControllerProvider.notifier)
              .addImageToActiveCharacter(image);
        }

        if (!creditService.consumeCredits(creditCost)) {
          if (mounted) context.push('/paywall');
          return;
        }

        final preview = images.firstOrNull;
        if (preview != null) {
          context.push(
            '/gallery/detail',
            extra: {
              'imageUrl': preview.imageUrl,
              'heroTag': 'generated_${DateTime.now().millisecondsSinceEpoch}',
              'characterId': activeCharacter.id,
            },
          );
        }
      },
    );

    if (mounted) {
      setState(() => _isGenerating = false);
    }
  }

  // ─────────────────────────────────────────────
  // UI (v1.1): sade ana ekran
  // Karakter → Prompt kartı (fikir çipleri + Seçenekler) → Üret → Son içerikler
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(characterControllerProvider);
    final catalog = ref.watch(promptCatalogProvider);
    final credits = ref.watch(creditServiceProvider);
    final activeCharacter = _activeCharacter(state);
    final recentImages = _activeImages(state, activeCharacter);

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopBar(credits),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (activeCharacter != null)
                        _buildCharacterHeader(
                          state,
                          activeCharacter,
                          recentImages.firstOrNull?.imageUrl,
                        )
                      else
                        _buildEmptyCharacterCard(),
                      const SizedBox(height: 16),
                      _buildPromptCard(catalog),
                      const SizedBox(height: 16),
                      _buildGenerateButton(
                        catalog: catalog,
                        credits: credits,
                        hasActiveCharacter: activeCharacter != null,
                      ),
                      const SizedBox(height: 32),
                      _buildSectionHeader(
                        context.tr('recent_content'),
                        onSeeAll: recentImages.isEmpty
                            ? null
                            : () => context.go('/gallery'),
                      ),
                      const SizedBox(height: 12),
                      if (activeCharacter != null && recentImages.isNotEmpty)
                        _buildRecentGrid(recentImages.take(9).toList())
                      else
                        _buildEmptyRecent(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Üst bar ──

  Widget _buildTopBar(int credits) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 6),
      child: Row(
        children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (rect) =>
                AppConstants.accentGradient.createShader(rect),
            child: const Text(
              'InstaGen',
              style: TextStyle(
                color: CupertinoColors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const Spacer(),
          _buildCreditPill(credits),
        ],
      ),
    );
  }

  Widget _buildCreditPill(int credits) {
    return GestureDetector(
      onTap: () => context.push('/paywall', extra: 1),
      child: Container(
        height: 36,
        padding: const EdgeInsets.only(left: 6, right: 12),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppConstants.border(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                gradient: AppConstants.accentGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.bolt_fill,
                color: CupertinoColors.white,
                size: 13,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              credits.toString(),
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              CupertinoIcons.plus,
              color: AppConstants.textSecondary(context),
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  // ── Karakter ──

  Widget _buildCharacterHeader(
    CharacterState state,
    Character character,
    String? avatarUrl,
  ) {
    final dna = character.dnaJson;
    final lock = dna['character_lock'] is Map<String, dynamic>
        ? dna['character_lock'] as Map<String, dynamic>
        : dna;
    final niche = (lock['niche'] ?? lock['vibe'] ?? 'Influencer').toString();
    final canSwitch = state.characters.length > 1;

    return GestureDetector(
      onTap: canSwitch ? () => _openCharacterSwitcher(state) : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
          border: Border.all(color: AppConstants.border(context)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                gradient: AppConstants.accentGradient,
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppConstants.surface(context),
                  shape: BoxShape.circle,
                ),
                child: _avatarWidget(url: avatarUrl, radius: 24),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    character.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    niche,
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
            if (canSwitch)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppConstants.elevatedSurface(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('home_switch'),
                      style: TextStyle(
                        color: AppConstants.textPrimary(context),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      CupertinoIcons.chevron_down,
                      size: 12,
                      color: AppConstants.textSecondary(context),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCharacterCard() {
    return GestureDetector(
      onTap: () => context.go('/setup'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppConstants.accentGradient,
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
          boxShadow: [
            BoxShadow(
              color: AppConstants.primaryColor.withValues(alpha: 0.30),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: CupertinoColors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: const Icon(
                CupertinoIcons.person_crop_circle_badge_plus,
                color: CupertinoColors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('ob_step_1_title'),
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.tr('ob_step_1_desc'),
                    style: TextStyle(
                      color: CupertinoColors.white.withValues(alpha: 0.85),
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              CupertinoIcons.arrow_right_circle_fill,
              color: CupertinoColors.white,
              size: 30,
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarWidget({required String? url, required double radius}) {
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
                )
              : AppImage(path: url, fit: BoxFit.cover),
        ),
      ),
    );
  }

  // ── Prompt kartı ──

  int get _filledAdvancedCount =>
      _sceneControllers.values.where((c) => c.text.trim().isNotEmpty).length;

  Widget _buildPromptCard(PromptCatalog catalog) {
    final activePreset = _activePreset(catalog);
    final activeContentAngle = _activeContentAngle(catalog);

    return AnimatedBuilder(
      animation: Listenable.merge([_promptFocusNode, _promptController]),
      builder: (context, _) {
        final focused = _promptFocusNode.hasFocus;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: AppConstants.surface(context),
            borderRadius: BorderRadius.circular(AppConstants.radiusL),
            border: Border.all(
              color: focused
                  ? AppConstants.primaryColor.withValues(alpha: 0.8)
                  : AppConstants.border(context),
              width: focused ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  context.tr('home_prompt_title'),
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              CupertinoTextField(
                controller: _promptController,
                focusNode: _promptFocusNode,
                minLines: 3,
                maxLines: 6,
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 16,
                  height: 1.35,
                ),
                placeholder:
                    (_selectedPresetId != null ||
                        _selectedContentAngleId != null)
                    ? context.tr('home_prompt_optional')
                    : context.tr('home_prompt_placeholder'),
                placeholderStyle: TextStyle(
                  color: AppConstants.textTertiary(context),
                  fontSize: 16,
                  height: 1.35,
                ),
                decoration: const BoxDecoration(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                autocorrect: false,
                keyboardAppearance: AppConstants.keyboardAppearance(context),
                smartQuotesType: SmartQuotesType.disabled,
                smartDashesType: SmartDashesType.disabled,
                textInputAction: TextInputAction.newline,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
              _buildIdeaChips(catalog),
              if (activePreset != null || activeContentAngle != null)
                _buildSelectionSummary(
                  preset: activePreset,
                  contentAngle: activeContentAngle,
                ),
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 12),
                color: AppConstants.border(context).withValues(alpha: 0.6),
              ),
              _buildOptionsRow(catalog),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIdeaChips(PromptCatalog catalog) {
    final hasLibrary = catalog.promptLibrary.isNotEmpty;
    final angles = catalog.contentAngles;
    final itemCount = (hasLibrary ? 1 : 0) + angles.length;
    if (itemCount == 0) return const SizedBox.shrink();

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (hasLibrary && index == 0) {
            return _chip(
              label: context.tr('prompt_library'),
              icon: CupertinoIcons.square_grid_2x2_fill,
              selected: _selectedPresetId != null,
              emphasized: true,
              onTap: () => _openPromptLibrary(catalog),
            );
          }
          final item = angles[index - (hasLibrary ? 1 : 0)];
          return _chip(
            label: item.titleFor(context.l10n.locale.languageCode),
            selected: item.id == _selectedContentAngleId,
            onTap: () => _applyContentAngle(item),
          );
        },
      ),
    );
  }

  Future<void> _openPromptLibrary(PromptCatalog catalog) async {
    final selected = await PromptLibrarySheet.show(
      context,
      templates: catalog.promptLibrary,
      selectedId: _selectedPresetId,
    );
    if (selected != null) {
      _applyPromptTemplate(selected);
    }
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    bool emphasized = false,
  }) {
    final highlight = selected || emphasized;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppConstants.accentGradient : null,
          color: selected
              ? null
              : highlight
              ? AppConstants.primarySurface(context)
              : AppConstants.elevatedSurface(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected
                    ? CupertinoColors.white
                    : AppConstants.primaryColor,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? CupertinoColors.white
                    : highlight
                    ? AppConstants.primaryColor
                    : AppConstants.textSecondary(context),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionSummary({
    required PromptSceneTemplate? preset,
    required PromptContentTemplate? contentAngle,
  }) {
    final parts = <String>[
      if (preset != null) preset.titleFor(context.l10n.locale.languageCode),
      if (contentAngle != null)
        contentAngle.titleFor(context.l10n.locale.languageCode),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.sparkles,
            size: 14,
            color: AppConstants.primaryColor,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              parts.join(' + '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppConstants.textSecondary(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(32, 28),
            onPressed: _clearSelections,
            child: Text(
              context.tr('clear'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsRow(PromptCatalog catalog) {
    final filled = _filledAdvancedCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          _optionButton(
            icon: CupertinoIcons.sparkles,
            label:
                '${context.tr(_selectedImageQuality.labelKey)} · ${_selectedImageQuality.creditCost}',
            onTap: () => _openOptionsSheet(catalog),
          ),
          _optionButton(
            icon: CupertinoIcons.slider_horizontal_3,
            label: filled > 0
                ? '${context.tr('home_details')} · $filled'
                : context.tr('home_details'),
            onTap: () => _openOptionsSheet(catalog),
          ),
          const Spacer(),
          if (_promptController.text.isNotEmpty || filled > 0)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(36, 36),
              onPressed: _resetComposer,
              child: Icon(
                CupertinoIcons.arrow_counterclockwise,
                size: 18,
                color: AppConstants.textTertiary(context),
              ),
            ),
        ],
      ),
    );
  }

  void _resetComposer() {
    setState(() {
      _promptController.clear();
      for (final c in _sceneControllers.values) {
        c.clear();
      }
      _selectedPresetId = null;
      _selectedContentAngleId = null;
    });
  }

  Widget _optionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      minimumSize: const Size(36, 36),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppConstants.textSecondary(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: AppConstants.textSecondary(context),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Seçenekler paneli: kalite + gelişmiş sahne detayları ──

  Future<void> _openOptionsSheet(PromptCatalog catalog) async {
    FocusScope.of(context).unfocus();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          void update(VoidCallback fn) {
            setState(fn);
            setSheetState(() {});
          }

          final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
            ),
            padding: EdgeInsets.only(bottom: bottomInset),
            decoration: BoxDecoration(
              color: AppConstants.surface(sheetContext),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppConstants.radiusL),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 6),
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppConstants.border(sheetContext),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('home_options'),
                            style: TextStyle(
                              color: AppConstants.textPrimary(sheetContext),
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        CupertinoButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: Text(
                            context.tr('done'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sheetLabel(sheetContext, context.tr('image_quality')),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final quality
                                  in ImageGenerationQuality.values) ...[
                                Expanded(
                                  child: _buildQualityTile(
                                    sheetContext,
                                    quality,
                                    onTap: () => update(
                                      () => _selectedImageQuality = quality,
                                    ),
                                  ),
                                ),
                                if (quality !=
                                    ImageGenerationQuality.values.last)
                                  const SizedBox(width: 8),
                              ],
                            ],
                          ),
                          if (catalog.advancedFields.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _sheetLabel(
                              sheetContext,
                              context.tr('home_details'),
                            ),
                            const SizedBox(height: 10),
                            for (
                              var i = 0;
                              i < catalog.advancedFields.length;
                              i++
                            ) ...[
                              _buildCompactField(
                                controller: _sceneControllers[
                                    catalog.advancedFields[i].id]!,
                                focusNode: _sceneFocusNodes[
                                    catalog.advancedFields[i].id]!,
                                label: catalog.advancedFields[i].label,
                                placeholder:
                                    catalog.advancedFields[i].placeholder,
                                textInputAction:
                                    i == catalog.advancedFields.length - 1
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                onChanged: (_) => update(() {}),
                              ),
                              if (i < catalog.advancedFields.length - 1)
                                const SizedBox(height: 10),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sheetLabel(BuildContext ctx, String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: AppConstants.sectionLabel(ctx),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildQualityTile(
    BuildContext ctx,
    ImageGenerationQuality quality, {
    required VoidCallback onTap,
  }) {
    final selected = quality == _selectedImageQuality;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 72,
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          gradient: selected ? AppConstants.accentGradient : null,
          color: selected ? null : AppConstants.border(ctx),
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: selected
                ? AppConstants.primarySurface(ctx)
                : AppConstants.elevatedSurface(ctx),
            borderRadius: BorderRadius.circular(AppConstants.radiusM - 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.tr(quality.labelKey),
                style: TextStyle(
                  color: selected
                      ? AppConstants.primaryColor
                      : AppConstants.textPrimary(ctx),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.bolt_fill,
                    size: 11,
                    color: AppConstants.textTertiary(ctx),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${quality.creditCost}',
                    style: TextStyle(
                      color: AppConstants.textSecondary(ctx),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String placeholder,
    required TextInputAction textInputAction,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppConstants.textSecondary(context),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        CupertinoTextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          style: TextStyle(color: AppConstants.textPrimary(context)),
          placeholder: placeholder,
          placeholderStyle: TextStyle(
            color: AppConstants.textTertiary(context),
          ),
          decoration: BoxDecoration(
            color: AppConstants.fieldBackground(context),
            borderRadius: BorderRadius.circular(AppConstants.radiusS),
            border: Border.all(color: AppConstants.border(context)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          autocorrect: false,
          keyboardAppearance: AppConstants.keyboardAppearance(context),
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          textInputAction: textInputAction,
        ),
      ],
    );
  }

  // ── Üret butonu ──

  Widget _buildGenerateButton({
    required PromptCatalog catalog,
    required int credits,
    required bool hasActiveCharacter,
  }) {
    final creditCost = _imageCreditCost;

    // Karakter yokken üstteki kart zaten tek çağrı; burada ikinci buton yok.
    if (!hasActiveCharacter) return const SizedBox.shrink();

    if (credits < creditCost) {
      return GradientButton(
        label: context.tr('not_enough_credits'),
        icon: CupertinoIcons.bolt_fill,
        onPressed: () => context.push('/paywall'),
      );
    }

    return GradientButton(
      label: '${context.tr('generate_post')}  ·  $creditCost',
      icon: CupertinoIcons.sparkles,
      trailingIcon: CupertinoIcons.bolt_fill,
      loading: _isGenerating,
      onPressed: _isGenerating ? null : () => _generateFromPrompt(catalog),
    );
  }

  // ── Son içerikler ──

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: AppConstants.textPrimary(context),
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),
        if (onSeeAll != null)
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 32),
            onPressed: onSeeAll,
            child: Text(
              context.tr('see_all'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyRecent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppConstants.border(context)),
      ),
      child: Column(
        children: [
          Icon(
            CupertinoIcons.photo_on_rectangle,
            size: 32,
            color: AppConstants.textTertiary(context),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('no_images_yet'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppConstants.textSecondary(context),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentGrid(List<dynamic> images) {
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.8,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final image = images[index];
        final imageUrl = image.imageUrl;
        final heroTag = 'home_recent_$index';
        return GestureDetector(
          onTap: () {
            context.push(
              '/gallery/detail',
              extra: {
                'imageUrl': imageUrl,
                'heroTag': heroTag,
                'characterId': ref
                    .read(characterControllerProvider)
                    .activeCharacterId,
              },
            );
          },
          child: Hero(
            tag: heroTag,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
              child: ColoredBox(
                color: AppConstants.elevatedSurface(context),
                child: AppImage(path: imageUrl, fit: BoxFit.cover),
              ),
            ),
          ),
        );
      },
    );
  }
}
