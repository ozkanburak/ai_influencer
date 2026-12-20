import '../../../core/widgets/gradient_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/billing/credit_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

class CharacterCreationScreen extends ConsumerStatefulWidget {
  const CharacterCreationScreen({super.key});

  @override
  ConsumerState<CharacterCreationScreen> createState() =>
      _CharacterCreationScreenState();
}

class _CharacterCreationScreenState
    extends ConsumerState<CharacterCreationScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController(
    text: '23',
  );
  final TextEditingController _nicheController = TextEditingController(
    text: 'Lifestyle creator',
  );
  final TextEditingController _signatureFeatureController =
      TextEditingController(text: 'clean smile, polished camera presence');
  final TextEditingController _personalityController = TextEditingController(
    text: 'Confident, elegant, composed',
  );
  final TextEditingController _styleController = TextEditingController(
    text: 'minimal luxury, refined social content',
  );

  int _currentStep = 0;
  bool _showAdvanced = false;

  // ── Core fields (always visible) ──
  String gender = 'Female';
  String ethnicity = 'Caucasian';
  String hairColor = 'Blonde';
  String hairStyle = 'Soft waves';
  String eyeColor = 'Green';
  String bodyType = 'Slim';

  // ── Advanced fields (hidden by default) ──
  String skinTone = 'Olive';
  String skinUndertone = 'Neutral';
  String skinTexture = 'Smooth natural';
  String hairLength = 'Long';
  String hairVolume = 'Medium volume';
  String eyeShape = 'Almond';
  String facialShape = 'Oval';
  String eyebrowStyle = 'Soft arched';
  String noseShape = 'Straight';
  String lipShape = 'Balanced full';
  String height = '168 cm';
  String bodyFrame = 'Balanced proportions';

  static const _genders = ['Female', 'Male', 'Non-binary'];
  static const _ethnicities = [
    'Caucasian',
    'Asian',
    'Black',
    'Hispanic',
    'Middle Eastern',
    'Mediterranean',
    'South Asian',
    'Latina',
    'Mixed',
  ];
  static const _hairColors = [
    'Platinum blonde',
    'Blonde',
    'Dark blonde',
    'Light brown',
    'Brown',
    'Dark brown',
    'Black',
    'Auburn',
    'Copper red',
    'Silver',
  ];
  static const _hairStyles = [
    'Straight',
    'Soft waves',
    'Curly',
    'Loose curls',
    'Sleek bob',
    'Layered blowout',
    'Textured bob',
    'Ponytail',
    'Pixie',
  ];
  static const _eyeColors = [
    'Blue',
    'Green',
    'Brown',
    'Hazel',
    'Grey',
    'Amber',
  ];
  static const _bodyTypes = [
    'Slim',
    'Athletic',
    'Curvy',
    'Hourglass',
    'Lean fit',
    'Petite',
    'Plus-size',
  ];

  // ── Advanced option lists ──
  static const _skinTones = [
    'Porcelain',
    'Fair',
    'Light beige',
    'Olive',
    'Tan',
    'Deep',
    'Rich deep',
  ];
  static const _skinUndertones = ['Cool', 'Neutral', 'Warm', 'Golden'];
  static const _skinTextures = [
    'Smooth natural',
    'Soft freckles',
    'Natural glow',
    'Velvet matte',
    'Mature texture',
    'Sun-kissed texture',
  ];
  static const _hairLengths = [
    'Pixie short',
    'Short',
    'Shoulder length',
    'Long',
    'Very long',
  ];
  static const _hairVolumes = [
    'Sleek low volume',
    'Medium volume',
    'Full volume',
    'Thick textured',
  ];
  static const _eyeShapes = [
    'Almond',
    'Round',
    'Deep set',
    'Doe-eyed',
    'Hooded',
    'Sharp cat-eye',
  ];
  static const _facialShapes = [
    'Oval',
    'Heart',
    'Square',
    'Round',
    'Long',
    'Diamond',
  ];
  static const _eyebrowStyles = [
    'Soft arched',
    'Straight natural',
    'Defined arch',
    'Full feathered',
    'Slim polished',
  ];
  static const _noseShapes = [
    'Straight',
    'Soft button',
    'Refined narrow',
    'Roman',
    'Rounded tip',
  ];
  static const _lipShapes = [
    'Balanced full',
    'Soft heart shape',
    'Wide smile',
    'Defined cupid bow',
    'Natural slim',
  ];
  static const _heights = [
    '155 cm',
    '160 cm',
    '165 cm',
    '168 cm',
    '172 cm',
    '176 cm',
    '180 cm',
  ];
  static const _bodyFrames = [
    'Delicate frame',
    'Balanced proportions',
    'Long-limbed',
    'Broad shoulders',
    'Soft curves',
    'Strong athletic frame',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _nicheController.dispose();
    _signatureFeatureController.dispose();
    _personalityController.dispose();
    _styleController.dispose();
    super.dispose();
  }

  Future<void> _pickOption({
    required String title,
    required List<String> values,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    var selectedIndex = values.indexOf(currentValue);
    if (selectedIndex < 0) selectedIndex = 0;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Container(
        height: 300,
        color: AppConstants.surface(context),
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.tr('done')),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppConstants.textPrimary(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 64),
                ],
              ),
            ),
            const SizedBox(
              height: 1,
              child: ColoredBox(color: CupertinoColors.systemGrey),
            ),
            Expanded(
              child: CupertinoPicker(
                scrollController: FixedExtentScrollController(
                  initialItem: selectedIndex,
                ),
                itemExtent: 36,
                onSelectedItemChanged: (index) {
                  selectedIndex = index;
                  onSelected(values[index]);
                },
                children: values
                    .map(
                      (value) => Center(
                        child: Text(
                          value,
                          style: TextStyle(
                            color: AppConstants.textPrimary(context),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();

    // Step 1 → Step 2
    if (_currentStep < 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }

    // Step 2 → Generate
    final name = _nameController.text.trim().isEmpty
        ? 'InstaGen Persona'
        : _nameController.text.trim();

    final ageValue = _ageController.text.trim().isEmpty
        ? '23'
        : _ageController.text.trim();
    final nicheValue = _nicheController.text.trim().isEmpty
        ? 'Lifestyle creator'
        : _nicheController.text.trim();
    final signatureValue = _signatureFeatureController.text.trim().isEmpty
        ? 'clean smile, polished camera presence'
        : _signatureFeatureController.text.trim();
    final personalityValue = _personalityController.text.trim().isEmpty
        ? 'Confident, elegant, composed'
        : _personalityController.text.trim();
    final styleValue = _styleController.text.trim().isEmpty
        ? 'minimal luxury, refined social content'
        : _styleController.text.trim();

    final dnaJson = {
      'name': name,
      'character_lock': {
        'name': name,
        'age': ageValue,
        'ethnicity': ethnicity,
        'gender': gender,
        'niche': nicheValue,
        'hair': {
          'color': hairColor,
          'style': hairStyle,
          'length': hairLength,
          'volume': hairVolume,
        },
        'eyes': {'color': eyeColor, 'shape': eyeShape},
        'skin': {
          'tone': skinTone,
          'undertone': skinUndertone,
          'texture': skinTexture,
        },
        'face': {
          'shape': facialShape,
          'eyebrows': eyebrowStyle,
          'nose': noseShape,
          'lips': lipShape,
          'signature_feature': signatureValue,
        },
        'body': {'type': bodyType, 'height': height, 'frame': bodyFrame},
        'style': {'fashion': styleValue},
        'vibe': personalityValue,
      },
    };

    final creditService = ref.read(creditServiceProvider.notifier);
    if (!creditService.hasEnoughCredits(30)) {
      if (mounted) context.push('/paywall');
      return;
    }

    context.push('/setup/selection', extra: dnaJson);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          context.tr('new_influencer'),
          style: TextStyle(color: AppConstants.textPrimary(context)),
        ),
        leading: CupertinoButton(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          onPressed: () {
            if (_currentStep > 0) {
              _pageController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
              return;
            }
            if (context.canPop()) context.pop();
          },
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _buildUseMyFaceCard(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: StepIndicator(currentStep: _currentStep, totalSteps: 2),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (step) => setState(() => _currentStep = step),
                children: [_buildStepOne(), _buildStepTwo()],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: GradientFilledButton(
                  onPressed: _nextStep,
                  child: _currentStep == 1
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              CupertinoIcons.star_fill,
                              color: Color(0xFFF7C84A),
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${context.tr('generate_ai_character')} (30)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          context.tr('next_step'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  STEP 1 — Identity & Basics
  // ════════════════════════════════════════════════════════════
  Widget _buildStepOne() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            title: context.tr('the_basics'),
            subtitle: context.tr('basics_desc'),
          ),
          _buildTextField(
            context.tr('influencer_name'),
            _nameController,
            'e.g. Luna Digital',
          ),
          const SizedBox(height: 16),
          _buildPickerField(
            label: 'Gender',
            value: gender,
            values: _genders,
            onSelected: (value) => setState(() => gender = value),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            context.tr('estimated_age'),
            _ageController,
            'e.g. 23 or 60',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          _buildPickerField(
            label: context.tr('ethnicity'),
            value: ethnicity,
            values: _ethnicities,
            onSelected: (value) => setState(() => ethnicity = value),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Creator Niche',
            _nicheController,
            'e.g. fitness, luxury travel, fashion editor',
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  STEP 2 — Look & Style + Advanced toggle
  // ════════════════════════════════════════════════════════════
  Widget _buildStepTwo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            title: context.tr('appearance'),
            subtitle: 'Define the look and style of your influencer.',
          ),

          // ── Core appearance fields ──
          _buildPickerField(
            label: context.tr('hair_color'),
            value: hairColor,
            values: _hairColors,
            onSelected: (value) => setState(() => hairColor = value),
          ),
          const SizedBox(height: 16),
          _buildPickerField(
            label: context.tr('hair_style'),
            value: hairStyle,
            values: _hairStyles,
            onSelected: (value) => setState(() => hairStyle = value),
          ),
          const SizedBox(height: 16),
          _buildPickerField(
            label: context.tr('eye_color'),
            value: eyeColor,
            values: _eyeColors,
            onSelected: (value) => setState(() => eyeColor = value),
          ),
          const SizedBox(height: 16),
          _buildPickerField(
            label: context.tr('body_type'),
            value: bodyType,
            values: _bodyTypes,
            onSelected: (value) => setState(() => bodyType = value),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Style Direction',
            _styleController,
            'e.g. polished old money, sporty minimal, editorial luxury',
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            context.tr('personality_tags'),
            _personalityController,
            'e.g. mysterious, disciplined, flirtatious, entrepreneurial',
            maxLines: 2,
          ),

          // ── Advanced Settings toggle ──
          const SizedBox(height: 24),
          _buildAdvancedToggle(),

          if (_showAdvanced) ...[
            const SizedBox(height: 20),
            _buildAdvancedSection(),
          ],

          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConstants.surface(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppConstants.primaryColor.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.info_circle_fill,
                  color: AppConstants.primaryColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr('identity_lock_info'),
                    style: TextStyle(
                      color: AppConstants.textSecondary(
                        context,
                      ).withValues(alpha: 0.95),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Advanced Settings Toggle Button ──
  Widget _buildAdvancedToggle() {
    return GestureDetector(
      onTap: () => setState(() => _showAdvanced = !_showAdvanced),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppConstants.surface(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppConstants.border(context)),
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.slider_horizontal_3,
              color: AppConstants.primaryColor,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Advanced Settings',
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fine-tune face shape, skin, body details',
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              _showAdvanced
                  ? CupertinoIcons.chevron_up
                  : CupertinoIcons.chevron_down,
              color: AppConstants.textTertiary(context),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ── Advanced fields section ──
  Widget _buildAdvancedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPickerField(
          label: context.tr('skin_tone'),
          value: skinTone,
          values: _skinTones,
          onSelected: (value) => setState(() => skinTone = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Skin Undertone',
          value: skinUndertone,
          values: _skinUndertones,
          onSelected: (value) => setState(() => skinUndertone = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Skin Texture',
          value: skinTexture,
          values: _skinTextures,
          onSelected: (value) => setState(() => skinTexture = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Hair Length',
          value: hairLength,
          values: _hairLengths,
          onSelected: (value) => setState(() => hairLength = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Hair Volume',
          value: hairVolume,
          values: _hairVolumes,
          onSelected: (value) => setState(() => hairVolume = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Eye Shape',
          value: eyeShape,
          values: _eyeShapes,
          onSelected: (value) => setState(() => eyeShape = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Face Shape',
          value: facialShape,
          values: _facialShapes,
          onSelected: (value) => setState(() => facialShape = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Eyebrow Style',
          value: eyebrowStyle,
          values: _eyebrowStyles,
          onSelected: (value) => setState(() => eyebrowStyle = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Nose Shape',
          value: noseShape,
          values: _noseShapes,
          onSelected: (value) => setState(() => noseShape = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Lip Shape',
          value: lipShape,
          values: _lipShapes,
          onSelected: (value) => setState(() => lipShape = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Height',
          value: height,
          values: _heights,
          onSelected: (value) => setState(() => height = value),
        ),
        const SizedBox(height: 16),
        _buildPickerField(
          label: 'Body Frame',
          value: bodyFrame,
          values: _bodyFrames,
          onSelected: (value) => setState(() => bodyFrame = value),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Signature Feature',
          _signatureFeatureController,
          'e.g. beauty mark, sharp jawline, bright smile',
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildUseMyFaceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppConstants.border(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              CupertinoIcons.person_crop_circle_badge_checkmark,
              color: AppConstants.primaryColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use My Face',
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Skip AI character setup and use your own selfie as the main identity reference.',
                  style: TextStyle(
                    color: AppConstants.textSecondary(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => context.push('/setup/selfie'),
            child: Text(
              'Open',
              style: TextStyle(
                color: AppConstants.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppConstants.textPrimary(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: AppConstants.textSecondary(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String placeholder, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppConstants.textPrimary(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: controller,
          keyboardType: keyboardType,
          minLines: maxLines,
          maxLines: maxLines,
          style: TextStyle(color: AppConstants.textPrimary(context)),
          placeholder: placeholder,
          placeholderStyle: TextStyle(
            color: AppConstants.textTertiary(context),
          ),
          decoration: BoxDecoration(
            color: AppConstants.fieldBackground(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppConstants.border(context)),
          ),
          padding: const EdgeInsets.all(12),
        ),
      ],
    );
  }

  Widget _buildPickerField({
    required String label,
    required String value,
    required List<String> values,
    required ValueChanged<String> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppConstants.textPrimary(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _pickOption(
            title: label,
            values: values,
            currentValue: value,
            onSelected: onSelected,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: AppConstants.fieldBackground(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppConstants.border(context)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(color: AppConstants.textPrimary(context)),
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_up_chevron_down,
                  color: AppConstants.textTertiary(context),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        totalSteps,
        (index) => Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 8),
            decoration: BoxDecoration(
              color: index <= currentStep
                  ? AppConstants.primaryColor
                  : AppConstants.border(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
