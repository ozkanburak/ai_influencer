import '../../../core/widgets/gradient_button.dart';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/supabase_service.dart';
import 'character_state.dart';
import '../../../domain/entities/character.dart';

class UseMyFaceScreen extends ConsumerStatefulWidget {
  const UseMyFaceScreen({super.key});

  @override
  ConsumerState<UseMyFaceScreen> createState() => _UseMyFaceScreenState();
}

class _UseMyFaceScreenState extends ConsumerState<UseMyFaceScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController(
    text: '25',
  );
  final TextEditingController _nicheController = TextEditingController(
    text: 'Lifestyle creator',
  );
  final TextEditingController _styleController = TextEditingController(
    text: 'clean iPhone lifestyle content',
  );
  final TextEditingController _vibeController = TextEditingController(
    text: 'natural, confident, social-first',
  );
  final TextEditingController _hairColorController = TextEditingController();
  final TextEditingController _hairStyleController = TextEditingController();
  final TextEditingController _eyeColorController = TextEditingController();
  final TextEditingController _skinToneController = TextEditingController();
  final TextEditingController _faceShapeController = TextEditingController();
  final TextEditingController _bodyTypeController = TextEditingController();

  String _gender = 'Female';
  String _ethnicity = 'Caucasian';
  String? _selectedImagePath;
  bool _isPicking = false;
  bool _isSaving = false;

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
    'Black',
    'Dark Brown',
    'Brown',
    'Light Brown',
    'Auburn',
    'Red',
    'Blonde',
    'Platinum Blonde',
    'Gray',
    'White',
  ];
  static const _eyeColors = [
    'Brown',
    'Dark Brown',
    'Hazel',
    'Green',
    'Blue',
    'Gray',
    'Amber',
    'Black',
  ];
  static const _skinTones = [
    'Fair',
    'Light',
    'Medium',
    'Olive',
    'Tan',
    'Brown',
    'Dark Brown',
    'Deep',
  ];
  static const _faceShapes = [
    'Oval',
    'Round',
    'Square',
    'Heart',
    'Oblong',
    'Diamond',
  ];
  static const _bodyTypes = [
    'Slim',
    'Athletic',
    'Average',
    'Curvy',
    'Muscular',
    'Plus-size',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _nicheController.dispose();
    _styleController.dispose();
    _vibeController.dispose();
    _hairColorController.dispose();
    _hairStyleController.dispose();
    _eyeColorController.dispose();
    _skinToneController.dispose();
    _faceShapeController.dispose();
    _bodyTypeController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isPicking) return;

    // Kamera veya galeri seçimi sun
    final source = await showCupertinoModalPopup<ImageSource>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Select Photo Source'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(ImageSource.camera),
            child: const Text('Take a Selfie'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(ImageSource.gallery),
            child: const Text('Choose from Gallery'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );

    if (source == null) return;

    setState(() => _isPicking = true);
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        preferredCameraDevice: CameraDevice.front,
      );
      if (image == null) return;

      final persistentPath = await _persistPickedImage(image);
      if (!mounted) return;
      setState(() => _selectedImagePath = persistentPath);
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  Future<String> _persistPickedImage(XFile image) async {
    final appDirectory = await getApplicationDocumentsDirectory();
    final imagesDirectory = Directory('${appDirectory.path}/user_faces');
    if (!await imagesDirectory.exists()) {
      await imagesDirectory.create(recursive: true);
    }

    final rawExtension = image.path.split('.').last.toLowerCase();
    final extension = rawExtension.isEmpty ? 'jpg' : rawExtension;
    final fileName = 'face_${DateTime.now().microsecondsSinceEpoch}.$extension';
    final targetPath = '${imagesDirectory.path}/$fileName';
    await File(image.path).copy(targetPath);
    return targetPath;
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

  Future<void> _showMessage(String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(context.tr('notice')),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _continueWithMyFace() async {
    if (_selectedImagePath == null || _selectedImagePath!.isEmpty) {
      await _showMessage(
        'Please select a clear selfie first. We will use it as your main reference image.',
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim().isEmpty
          ? 'My Face Profile'
          : _nameController.text.trim();
      final age = _ageController.text.trim().isEmpty
          ? '25'
          : _ageController.text.trim();
      final niche = _nicheController.text.trim().isEmpty
          ? 'Lifestyle creator'
          : _nicheController.text.trim();
      final fashion = _styleController.text.trim().isEmpty
          ? 'clean iPhone lifestyle content'
          : _styleController.text.trim();
      final vibe = _vibeController.text.trim().isEmpty
          ? 'natural, confident, social-first'
          : _vibeController.text.trim();
      final hairColor = _hairColorController.text.trim();
      final hairStyle = _hairStyleController.text.trim();
      final eyeColor = _eyeColorController.text.trim();
      final skinTone = _skinToneController.text.trim();
      final faceShape = _faceShapeController.text.trim();
      final bodyType = _bodyTypeController.text.trim();

      final userId =
          await SupabaseService.instance.ensureAuthenticated() ??
          SupabaseService.instance.currentUserId ??
          'offline_user';

      // character_lock wrapper oluştur (normal akışla aynı yapı)
      final characterLock = <String, dynamic>{
        'name': name,
        'age': age,
        'gender': _gender,
        'ethnicity': _ethnicity,
        'niche': niche,
        'vibe': vibe,
        if (hairColor.isNotEmpty || hairStyle.isNotEmpty)
          'hair': {
            if (hairColor.isNotEmpty) 'color': hairColor,
            if (hairStyle.isNotEmpty) 'style': hairStyle,
          },
        if (eyeColor.isNotEmpty) 'eyes': {'color': eyeColor},
        if (skinTone.isNotEmpty) 'skin': {'tone': skinTone},
        if (faceShape.isNotEmpty) 'face': {'shape': faceShape},
        if (bodyType.isNotEmpty) 'body': {'type': bodyType},
        'style': {'fashion': fashion},
      };

      final character = Character(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        name: name,
        dnaJson: {'character_lock': characterLock, 'source_mode': 'user_face'},
        referenceImageUrl: _selectedImagePath,
        createdAt: DateTime.now(),
      );

      ref
          .read(characterControllerProvider.notifier)
          .addCharacter(character, _selectedImagePath!);

      if (!mounted) return;
      context.go('/home');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String placeholder, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppConstants.textPrimary(context),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        CupertinoTextField(
          controller: controller,
          keyboardType: keyboardType,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          placeholder: placeholder,
          style: TextStyle(color: AppConstants.textPrimary(context)),
          placeholderStyle: TextStyle(
            color: AppConstants.textSecondary(context),
          ),
          decoration: BoxDecoration(
            color: AppConstants.fieldBackground(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppConstants.border(context)),
          ),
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
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => _pickOption(
            title: label,
            values: values,
            currentValue: value,
            onSelected: onSelected,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: AppConstants.fieldBackground(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppConstants.border(context)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 16,
                    ),
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_up_chevron_down,
                  color: AppConstants.textSecondary(context),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          'Use My Face',
          style: TextStyle(color: AppConstants.textPrimary(context)),
        ),
        leading: CupertinoButton(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Skip AI character creation and use your own face as the main identity reference.',
                style: TextStyle(
                  color: AppConstants.textSecondary(context),
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _isPicking ? null : _pickPhoto,
                child: Container(
                  width: double.infinity,
                  height: 260,
                  decoration: BoxDecoration(
                    color: AppConstants.surface(context),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppConstants.border(context)),
                  ),
                  child: _selectedImagePath == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.person_crop_square,
                              size: 42,
                              color: AppConstants.primaryColor,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _isPicking
                                  ? 'Opening...'
                                  : 'Take or Choose Selfie',
                              style: TextStyle(
                                color: AppConstants.textPrimary(context),
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Use a clear front-facing selfie with good lighting.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppConstants.textSecondary(context),
                              ),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.file(
                            File(_selectedImagePath!),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              if (_selectedImagePath != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _isPicking ? null : _pickPhoto,
                  child: const Text('Choose another photo'),
                ),
              const SizedBox(height: 16),
              _buildTextField('Profile Name', _nameController, 'e.g. Burak'),
              const SizedBox(height: 16),
              _buildTextField(
                'Estimated Age',
                _ageController,
                'e.g. 28',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Gender',
                value: _gender,
                values: _genders,
                onSelected: (value) => setState(() => _gender = value),
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Ethnicity',
                value: _ethnicity,
                values: _ethnicities,
                onSelected: (value) => setState(() => _ethnicity = value),
              ),
              const SizedBox(height: 24),
              Text(
                'Appearance Details',
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Fill in as many details as you can for more accurate results.',
                style: TextStyle(
                  color: AppConstants.textSecondary(context),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Hair Color',
                value: _hairColorController.text.isEmpty
                    ? _hairColors.first
                    : _hairColorController.text,
                values: _hairColors,
                onSelected: (v) =>
                    setState(() => _hairColorController.text = v),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Hair Style',
                _hairStyleController,
                'e.g. straight, wavy, curly, short bob',
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Eye Color',
                value: _eyeColorController.text.isEmpty
                    ? _eyeColors.first
                    : _eyeColorController.text,
                values: _eyeColors,
                onSelected: (v) => setState(() => _eyeColorController.text = v),
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Skin Tone',
                value: _skinToneController.text.isEmpty
                    ? _skinTones.first
                    : _skinToneController.text,
                values: _skinTones,
                onSelected: (v) => setState(() => _skinToneController.text = v),
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Face Shape',
                value: _faceShapeController.text.isEmpty
                    ? _faceShapes.first
                    : _faceShapeController.text,
                values: _faceShapes,
                onSelected: (v) =>
                    setState(() => _faceShapeController.text = v),
              ),
              const SizedBox(height: 16),
              _buildPickerField(
                label: 'Body Type',
                value: _bodyTypeController.text.isEmpty
                    ? _bodyTypes.first
                    : _bodyTypeController.text,
                values: _bodyTypes,
                onSelected: (v) => setState(() => _bodyTypeController.text = v),
              ),
              const SizedBox(height: 24),
              Text(
                'Content Profile',
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Creator Niche',
                _nicheController,
                'e.g. fitness, lifestyle, travel',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Style Direction',
                _styleController,
                'e.g. clean luxury iPhone content',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Vibe',
                _vibeController,
                'e.g. calm, playful, elegant',
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: GradientFilledButton(
                  onPressed: _isSaving ? null : _continueWithMyFace,
                  child: Text(
                    _isSaving ? 'Saving...' : 'Use This Face',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
