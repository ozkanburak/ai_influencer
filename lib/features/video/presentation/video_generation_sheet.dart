import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/billing/video_credit_calculator.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/gradient_button.dart';

/// Video oluşturma paneli (v1.1).
/// Hareket şablonu + isteğe bağlı not + süre + kalite + ses → maliyet.
class VideoGenerationSheet extends StatefulWidget {
  const VideoGenerationSheet({
    super.key,
    required this.sourceImageUrl,
    this.defaultPrompt,
    required this.availableCredits,
  });

  final String sourceImageUrl;

  /// Geriye dönük uyumluluk için tutulur; artık alanı önceden doldurmaz.
  final String? defaultPrompt;
  final int availableCredits;

  static Future<VideoGenerationConfig?> show(
    BuildContext context, {
    required String sourceImageUrl,
    String? defaultPrompt,
    required int availableCredits,
  }) {
    return showCupertinoModalPopup<VideoGenerationConfig>(
      context: context,
      builder: (_) => VideoGenerationSheet(
        sourceImageUrl: sourceImageUrl,
        defaultPrompt: defaultPrompt,
        availableCredits: availableCredits,
      ),
    );
  }

  @override
  State<VideoGenerationSheet> createState() => _VideoGenerationSheetState();
}

class _MotionPreset {
  const _MotionPreset(this.id, this.labelKey, this.icon, this.prompt);

  final String id;
  final String labelKey;
  final IconData icon;

  /// Modele gidecek İngilizce hareket tarifi.
  final String prompt;
}

class _VideoGenerationSheetState extends State<VideoGenerationSheet> {
  static const List<_MotionPreset> _presets = [
    _MotionPreset(
      'natural',
      'vm_natural',
      CupertinoIcons.wind,
      'subtle natural movement, gentle breathing, soft blinking, slight head tilt',
    ),
    _MotionPreset(
      'smile',
      'vm_smile',
      CupertinoIcons.smiley,
      'looks into the camera and breaks into a warm, natural smile',
    ),
    _MotionPreset(
      'walk',
      'vm_walk',
      CupertinoIcons.person_crop_rectangle,
      'walks slowly toward the camera with relaxed, confident steps',
    ),
    _MotionPreset(
      'hair',
      'vm_hair',
      CupertinoIcons.sparkles,
      'hair moves softly in the breeze, glances over the shoulder',
    ),
    _MotionPreset(
      'turn',
      'vm_turn',
      CupertinoIcons.arrow_turn_up_right,
      'turns the head toward the camera and holds a confident look',
    ),
    _MotionPreset(
      'cinematic',
      'vm_cinematic',
      CupertinoIcons.camera,
      'slow cinematic camera push-in, the subject moves naturally',
    ),
  ];

  static const List<int> _durationOptions = [4, 8, 12, 16];
  static const List<int> _resolutionOptions = [540, 720, 1080];

  final TextEditingController _noteController = TextEditingController();

  String _presetId = 'natural';
  int _duration = 4;
  int _resolution = 720;
  bool _audio = true;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int get _creditCost => VideoCreditCalculator.calculate(
    duration: _duration,
    resolution: _resolution,
    audio: _audio,
  );

  bool get _canAfford => _creditCost <= widget.availableCredits;

  String get _composedPrompt {
    final preset = _presets.firstWhere((p) => p.id == _presetId);
    final note = _noteController.text.trim();
    return note.isEmpty ? preset.prompt : '${preset.prompt}. $note';
  }

  void _submit() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(
      VideoGenerationConfig(
        prompt: _composedPrompt,
        duration: _duration,
        resolution: _resolution,
        audio: _audio,
        creditCost: _creditCost,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusL),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppConstants.border(context),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            _buildHeader(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(context.tr('vm_motion')),
                    const SizedBox(height: 10),
                    _buildPresetGrid(),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: _noteController,
                      minLines: 1,
                      maxLines: 3,
                      placeholder: context.tr('vm_note_placeholder'),
                      placeholderStyle: TextStyle(
                        color: AppConstants.textTertiary(context),
                      ),
                      style: TextStyle(
                        color: AppConstants.textPrimary(context),
                      ),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppConstants.fieldBackground(context),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusS,
                        ),
                        border: Border.all(color: AppConstants.border(context)),
                      ),
                      keyboardAppearance: AppConstants.keyboardAppearance(
                        context,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _label(context.tr('video_duration')),
                    const SizedBox(height: 10),
                    _buildSegmented<int>(
                      values: _durationOptions,
                      selected: _duration,
                      labelOf: (v) => '${v}s',
                      onSelect: (v) => setState(() => _duration = v),
                    ),
                    const SizedBox(height: 22),
                    _label(context.tr('video_quality')),
                    const SizedBox(height: 10),
                    _buildSegmented<int>(
                      values: _resolutionOptions,
                      selected: _resolution,
                      labelOf: (v) => '${v}p',
                      onSelect: (v) => setState(() => _resolution = v),
                    ),
                    const SizedBox(height: 14),
                    _buildAudioRow(),
                  ],
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.radiusS),
            child: SizedBox(
              width: 48,
              height: 60,
              child: AppImage(path: widget.sourceImageUrl, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('create_video'),
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('vm_subtitle'),
                  style: TextStyle(
                    color: AppConstants.textSecondary(context),
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.all(8),
            minimumSize: const Size(36, 36),
            onPressed: () => Navigator.of(context).pop(),
            child: Icon(
              CupertinoIcons.xmark_circle_fill,
              color: AppConstants.textTertiary(context),
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: AppConstants.sectionLabel(context),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildPresetGrid() {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.35,
      padding: EdgeInsets.zero,
      children: [
        for (final preset in _presets)
          _selectableTile(
            selected: preset.id == _presetId,
            onTap: () => setState(() => _presetId = preset.id),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  preset.icon,
                  size: 20,
                  color: preset.id == _presetId
                      ? AppConstants.primaryColor
                      : AppConstants.textSecondary(context),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(preset.labelKey),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: preset.id == _presetId
                        ? AppConstants.primaryColor
                        : AppConstants.textPrimary(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _selectableTile({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          gradient: selected ? AppConstants.accentGradient : null,
          color: selected ? null : AppConstants.border(context),
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppConstants.primarySurface(context)
                : AppConstants.elevatedSurface(context),
            borderRadius: BorderRadius.circular(AppConstants.radiusM - 1.5),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildSegmented<T>({
    required List<T> values,
    required T selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppConstants.elevatedSurface(context),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(value);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: value == selected
                        ? AppConstants.accentGradient
                        : null,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusS,
                    ),
                  ),
                  child: Text(
                    labelOf(value),
                    style: TextStyle(
                      color: value == selected
                          ? CupertinoColors.white
                          : AppConstants.textSecondary(context),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAudioRow() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppConstants.elevatedSurface(context),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
      ),
      child: Row(
        children: [
          Icon(
            _audio
                ? CupertinoIcons.speaker_2_fill
                : CupertinoIcons.speaker_slash_fill,
            color: AppConstants.textSecondary(context),
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('video_audio'),
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _audio
                      ? context.tr('audio_on_desc')
                      : context.tr('audio_off_desc'),
                  style: TextStyle(
                    color: AppConstants.textSecondary(context),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: _audio,
            activeTrackColor: AppConstants.primaryColor,
            onChanged: (v) => setState(() => _audio = v),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AppConstants.border(context).withValues(alpha: 0.6),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${context.tr('total_cost')}: $_creditCost ${context.tr('credits_unit')}',
                style: TextStyle(
                  color: AppConstants.textPrimary(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${context.tr('your_balance')}: ${widget.availableCredits}',
                style: TextStyle(
                  color: _canAfford
                      ? AppConstants.textTertiary(context)
                      : CupertinoColors.systemRed,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GradientButton(
            label: _canAfford
                ? '${context.tr('generate_video')}  ·  $_creditCost'
                : context.tr('not_enough_credits'),
            icon: _canAfford
                ? CupertinoIcons.videocam_fill
                : CupertinoIcons.bolt_fill,
            trailingIcon: _canAfford ? CupertinoIcons.bolt_fill : null,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Video oluşturma konfigürasyonu (panelden döner)
class VideoGenerationConfig {
  const VideoGenerationConfig({
    required this.prompt,
    required this.duration,
    required this.resolution,
    required this.audio,
    required this.creditCost,
  });

  final String prompt;
  final int duration;
  final int resolution;
  final bool audio;
  final int creditCost;
}
