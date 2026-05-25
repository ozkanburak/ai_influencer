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
  bool _showAdvanced = false;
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

  String _valueOrCatalogDefault(PromptCatalog catalog, String fieldId) {
    final controller = _sceneControllers[fieldId];
    final fallback = catalog.fieldById(fieldId).defaultValue;
    final value = controller?.text.trim() ?? '';
    return value.isEmpty ? fallback : value;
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
      _showAdvanced = true;
      _promptController.text = template.subject;
      for (final entry in template.scene.entries) {
        final controller = _sceneControllers[entry.key];
        if (controller != null) {
          controller.text = entry.value;
        }
      }
    });
  }

  void _applyContentAngle(PromptContentTemplate template) {
    setState(() {
      _selectedContentAngleId = template.id;
      _showAdvanced = true;
      if (_promptController.text.trim().isEmpty || _selectedPresetId == null) {
        _promptController.text = template.subject;
      }
      for (final entry in template.scene.entries) {
        final controller = _sceneControllers[entry.key];
        if (controller != null && controller.text.trim().isEmpty) {
          controller.text = entry.value;
        }
      }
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

    final prompt = _promptController.text.trim();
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
              _buildTopBar(state, credits),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (activeCharacter != null)
                        _buildCharacterCard(
                          activeCharacter,
                          recentImages.firstOrNull?.imageUrl,
                        )
                      else
                        _buildEmptyCharacterCard(),
                      const SizedBox(height: 20),
                      _buildPromptComposer(
                        hasActiveCharacter: activeCharacter != null,
                        catalog: catalog,
                        availableCredits: credits,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        context.tr('recent_content'),
                        style: TextStyle(
                          color: AppConstants.textPrimary(context),
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (activeCharacter != null && recentImages.isNotEmpty)
                        _buildRecentGrid(recentImages)
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              context.tr('no_images_yet'),
                              style: TextStyle(
                                color: AppConstants.textSecondary(
                                  context,
                                ).withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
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

  Widget _buildTopBar(CharacterState state, int credits) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'InstaGen: AI Influencer',
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 18, // Reduced from 28
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
          ),
          _buildCreditPill(credits),
          if (state.characters.length > 1) ...[
            const SizedBox(width: 4),
            CupertinoButton(
              minimumSize: Size.zero,
              padding: const EdgeInsets.all(8),
              onPressed: () => _openCharacterSwitcher(state),
              child: Icon(
                CupertinoIcons.person_2,
                color: AppConstants.textPrimary(context),
                size: 22,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCreditPill(int credits) {
    return GestureDetector(
      onTap: () => context.push('/paywall', extra: 1),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppConstants.border(context).withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: CupertinoColors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              CupertinoIcons.bolt_fill,
              color: Color(0xFFF7C84A),
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              credits.toString(),
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: AppConstants.primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.plus,
                color: CupertinoColors.white,
                size: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterCard(Character character, String? avatarUrl) {
    final dna = character.dnaJson;
    // character_lock wrapper varsa içinden oku, yoksa düz dna'dan
    final lock = dna['character_lock'] is Map<String, dynamic>
        ? dna['character_lock'] as Map<String, dynamic>
        : dna;
    final subtitle =
        "${lock['ethnicity'] ?? ''} ${lock['gender'] ?? ''} • ${lock['niche'] ?? lock['vibe'] ?? 'Influencer'}";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppConstants.primaryColor,
            AppConstants.primaryColor.withValues(alpha: 0.78),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppConstants.cardShadow(context),
      ),
      child: Row(
        children: [
          _avatarWidget(url: avatarUrl, radius: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  character.name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: CupertinoColors.white,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: CupertinoColors.white.withValues(alpha: 0.78),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCharacterCard() {
    return GestureDetector(
      onTap: () => context.go('/setup'),
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppConstants.border(context)),
          boxShadow: AppConstants.cardShadow(context),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(
                CupertinoIcons.person_crop_circle_badge_plus,
                color: AppConstants.primaryColor,
                size: 42,
              ),
              const SizedBox(height: 10),
              Text(
                context.tr('create_first_influencer'),
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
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

  Widget _buildPromptComposer({
    required bool hasActiveCharacter,
    required PromptCatalog catalog,
    required int availableCredits,
  }) {
    final activePreset = _activePreset(catalog);
    final activeContentAngle = _activeContentAngle(catalog);
    final creditCost = _imageCreditCost;
    final hasEnoughCredits = availableCredits >= creditCost;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppConstants.border(context)),
        boxShadow: AppConstants.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            catalog.composer.title,
            style: TextStyle(
              color: AppConstants.textPrimary(context),
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            catalog.composer.subtitle,
            style: TextStyle(
              color: AppConstants.textSecondary(
                context,
              ).withValues(alpha: 0.95),
            ),
          ),
          if (catalog.promptLibrary.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildPromptLibraryButton(catalog),
          ],
          if (catalog.contentAngles.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              context.tr('content_angles'),
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            _buildContentAngleRow(catalog),
          ],
          if (activePreset != null || activeContentAngle != null) ...[
            const SizedBox(height: 12),
            _buildSelectionSummary(
              preset: activePreset,
              contentAngle: activeContentAngle,
            ),
          ],
          const SizedBox(height: 12),
          _buildPromptField(catalog),
          const SizedBox(height: 12),
          _buildImageQualitySelector(),
          const SizedBox(height: 10),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: 16,
                    color: AppConstants.textSecondary(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _showAdvanced
                        ? context.tr('hide_advanced')
                        : context.tr('show_advanced'),
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _showAdvanced
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 16,
                    color: AppConstants.textSecondary(context),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              children: [
                const SizedBox(height: 8),
                for (
                  var index = 0;
                  index < catalog.advancedFields.length;
                  index++
                ) ...[
                  _buildCompactField(
                    controller:
                        _sceneControllers[catalog.advancedFields[index].id]!,
                    focusNode:
                        _sceneFocusNodes[catalog.advancedFields[index].id]!,
                    label: catalog.advancedFields[index].label,
                    placeholder: catalog.advancedFields[index].placeholder,
                    textInputAction: index == catalog.advancedFields.length - 1
                        ? TextInputAction.done
                        : TextInputAction.next,
                  ),
                  if (index < catalog.advancedFields.length - 1)
                    const SizedBox(height: 8),
                ],
              ],
            ),
            crossFadeState: _showAdvanced
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton.filled(
              onPressed: _isGenerating || !hasActiveCharacter
                  ? null
                  : hasEnoughCredits
                  ? () => _generateFromPrompt(catalog)
                  : () => context.push('/paywall'),
              child: _isGenerating
                  ? const CupertinoActivityIndicator()
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          CupertinoIcons.star_fill,
                          color: Color(0xFFF7C84A),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            hasEnoughCredits
                                ? '${context.tr('generate_post')} ($creditCost ${context.tr('credits_unit')})'
                                : context.tr('not_enough_credits'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageQualitySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              CupertinoIcons.sparkles,
              size: 15,
              color: AppConstants.primaryColor,
            ),
            const SizedBox(width: 6),
            Text(
              context.tr('image_quality'),
              style: TextStyle(
                color: AppConstants.textPrimary(context),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final quality in ImageGenerationQuality.values) ...[
              Expanded(child: _buildImageQualityOption(quality)),
              if (quality != ImageGenerationQuality.values.last)
                const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildImageQualityOption(ImageGenerationQuality quality) {
    final isSelected = quality == _selectedImageQuality;
    return GestureDetector(
      onTap: () => setState(() => _selectedImageQuality = quality),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppConstants.primaryColor.withValues(alpha: 0.15)
              : AppConstants.elevatedSurface(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppConstants.primaryColor
                : AppConstants.border(context),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.tr(quality.labelKey),
                maxLines: 1,
                style: TextStyle(
                  color: isSelected
                      ? AppConstants.primaryColor
                      : AppConstants.textPrimary(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${quality.creditCost} ${context.tr('credits_unit')}',
                maxLines: 1,
                style: TextStyle(
                  color: isSelected
                      ? AppConstants.primaryColor.withValues(alpha: 0.75)
                      : AppConstants.textTertiary(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromptLibraryButton(PromptCatalog catalog) {
    // Kategori sayısını hesapla
    final categories = <String>{};
    for (final t in catalog.promptLibrary) {
      categories.add(t.category);
    }

    return GestureDetector(
      onTap: () async {
        final selected = await PromptLibrarySheet.show(
          context,
          templates: catalog.promptLibrary,
          selectedId: _selectedPresetId,
        );
        if (selected != null) {
          _applyPromptTemplate(selected);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _selectedPresetId != null
              ? AppConstants.primaryColor.withValues(alpha: 0.10)
              : AppConstants.elevatedSurface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _selectedPresetId != null
                ? AppConstants.primaryColor
                : AppConstants.border(context),
          ),
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.square_grid_2x2,
              color: AppConstants.primaryColor,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('prompt_library'),
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${catalog.promptLibrary.length} prompts · ${categories.length} categories',
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              color: AppConstants.textTertiary(context),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentAngleRow(PromptCatalog catalog) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: catalog.contentAngles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = catalog.contentAngles[index];
          final selected = item.id == _selectedContentAngleId;
          return CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 0,
            onPressed: () => _applyContentAngle(item),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? AppConstants.primaryColor.withValues(alpha: 0.18)
                    : AppConstants.elevatedSurface(context),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? AppConstants.primaryColor
                      : AppConstants.border(context),
                ),
              ),
              child: Text(
                item.title,
                style: TextStyle(
                  color: selected
                      ? AppConstants.primaryColor
                      : AppConstants.textSecondary(context),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectionSummary({
    required PromptSceneTemplate? preset,
    required PromptContentTemplate? contentAngle,
  }) {
    final summaryParts = <String>[
      if (preset != null) preset.title,
      if (contentAngle != null) contentAngle.title,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppConstants.elevatedSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppConstants.border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${context.tr('active_direction')}: ${summaryParts.join(' + ')}',
              style: TextStyle(
                color: AppConstants.textSecondary(
                  context,
                ).withValues(alpha: 0.95),
                fontSize: 13,
              ),
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 0,
            onPressed: _clearSelections,
            child: Text(context.tr('clear')),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptField(PromptCatalog catalog) {
    return AnimatedBuilder(
      animation: _promptFocusNode,
      builder: (context, child) {
        final focused = _promptFocusNode.hasFocus;
        return Container(
          decoration: BoxDecoration(
            color: AppConstants.fieldBackground(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: focused
                  ? AppConstants.primaryColor.withValues(alpha: 0.85)
                  : AppConstants.border(context),
            ),
          ),
          child: CupertinoTextField(
            controller: _promptController,
            focusNode: _promptFocusNode,
            minLines: 2,
            maxLines: 4,
            style: TextStyle(color: AppConstants.textPrimary(context)),
            placeholder: catalog.composer.promptPlaceholder,
            placeholderStyle: TextStyle(
              color: AppConstants.textSecondary(context),
            ),
            decoration: const BoxDecoration(),
            padding: const EdgeInsets.all(12),
            autocorrect: false,
            keyboardAppearance: AppConstants.keyboardAppearance(context),
            smartQuotesType: SmartQuotesType.disabled,
            smartDashesType: SmartDashesType.disabled,
            textInputAction: TextInputAction.newline,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
        );
      },
    );
  }

  Widget _buildCompactField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String placeholder,
    required TextInputAction textInputAction,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppConstants.textSecondary(context).withValues(alpha: 0.9),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedBuilder(
          animation: focusNode,
          builder: (context, child) {
            final focused = focusNode.hasFocus;
            return Container(
              decoration: BoxDecoration(
                color: AppConstants.fieldBackground(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: focused
                      ? AppConstants.primaryColor.withValues(alpha: 0.85)
                      : AppConstants.border(context),
                ),
              ),
              child: CupertinoTextField(
                controller: controller,
                focusNode: focusNode,
                style: TextStyle(color: AppConstants.textPrimary(context)),
                placeholder: placeholder,
                placeholderStyle: TextStyle(
                  color: AppConstants.textSecondary(context),
                ),
                decoration: const BoxDecoration(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                autocorrect: false,
                keyboardAppearance: AppConstants.keyboardAppearance(context),
                smartQuotesType: SmartQuotesType.disabled,
                smartDashesType: SmartDashesType.disabled,
                textInputAction: textInputAction,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentGrid(List<dynamic> images) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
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
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: AppConstants.surface(context),
                child: AppImage(path: imageUrl, fit: BoxFit.cover),
              ),
            ),
          ),
        );
      },
    );
  }
}
