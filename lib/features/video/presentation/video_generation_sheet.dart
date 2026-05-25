import 'package:flutter/cupertino.dart';
import '../../../core/billing/video_credit_calculator.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

/// Video oluşturma ayarları bottom sheet.
/// Kullanıcı süre, kalite, ses ve prompt ayarlarını seçer.
class VideoGenerationSheet extends StatefulWidget {
  const VideoGenerationSheet({
    super.key,
    required this.sourceImageUrl,
    this.defaultPrompt,
    required this.availableCredits,
  });

  final String sourceImageUrl;
  final String? defaultPrompt;
  final int availableCredits;

  /// Bottom sheet'i gösterip seçilen ayarları döner.
  /// null ise kullanıcı iptal etti.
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

class _VideoGenerationSheetState extends State<VideoGenerationSheet> {
  late final TextEditingController _promptController;

  // Varsayılan değerler
  int _duration = 4; // 4–16 saniye (4'er artış)
  int _resolution = 720; // 540, 720, 1080
  bool _audio = false;

  static const List<int> _durationOptions = [4, 8, 12, 16];
  static const List<int> _resolutionOptions = [540, 720, 1080];

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.defaultPrompt ?? '');
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  int get _creditCost => VideoCreditCalculator.calculate(
        duration: _duration,
        resolution: _resolution,
        audio: _audio,
      );

  bool get _canGenerate => _creditCost <= widget.availableCredits;

  void _onGenerate() {
    if (!_canGenerate) return;
    Navigator.of(context).pop(
      VideoGenerationConfig(
        prompt: _promptController.text.trim(),
        duration: _duration,
        resolution: _resolution,
        audio: _audio,
        creditCost: _creditCost,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: AppConstants.surface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppConstants.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('create_video'),
                    style: TextStyle(
                      color: AppConstants.textPrimary(context),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 30,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppConstants.textSecondary(context),
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prompt alanı
                  _buildSectionTitle(context.tr('video_prompt')),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('video_prompt_hint'),
                    style: TextStyle(
                      color: AppConstants.textTertiary(context),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppConstants.fieldBackground(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppConstants.border(context)),
                    ),
                    child: CupertinoTextField(
                      controller: _promptController,
                      minLines: 2,
                      maxLines: 4,
                      style: TextStyle(
                        color: AppConstants.textPrimary(context),
                      ),
                      placeholder: context.tr('video_prompt_placeholder'),
                      placeholderStyle: TextStyle(
                        color: AppConstants.textSecondary(context),
                      ),
                      decoration: const BoxDecoration(),
                      padding: const EdgeInsets.all(12),
                      autocorrect: false,
                      keyboardAppearance:
                          AppConstants.keyboardAppearance(context),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Süre seçimi
                  _buildSectionTitle(context.tr('video_duration')),
                  const SizedBox(height: 10),
                  _buildDurationSelector(),

                  const SizedBox(height: 20),

                  // Kalite seçimi
                  _buildSectionTitle(context.tr('video_quality')),
                  const SizedBox(height: 10),
                  _buildQualitySelector(),

                  const SizedBox(height: 20),

                  // Ses toggle
                  _buildAudioToggle(),

                  const SizedBox(height: 20),

                  // Kredi özeti
                  _buildCreditSummary(),

                  const SizedBox(height: 20),

                  // Generate butonu
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      onPressed: _canGenerate ? _onGenerate : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            CupertinoIcons.videocam_fill,
                            color: CupertinoColors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _canGenerate
                                ? '${context.tr('generate_video')} ($_creditCost)'
                                : context.tr('not_enough_credits'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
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
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: AppConstants.textPrimary(context),
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildDurationSelector() {
    return Row(
      children: _durationOptions.map((dur) {
        final isSelected = dur == _duration;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: dur != _durationOptions.last ? 8 : 0,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _duration = dur),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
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
                  children: [
                    Text(
                      '${dur}s',
                      style: TextStyle(
                        color: isSelected
                            ? AppConstants.primaryColor
                            : AppConstants.textPrimary(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    if (dur == 4)
                      Text(
                        'Min',
                        style: TextStyle(
                          color: isSelected
                              ? AppConstants.primaryColor
                                  .withValues(alpha: 0.7)
                              : AppConstants.textTertiary(context),
                          fontSize: 11,
                        ),
                      ),
                    if (dur == 16)
                      Text(
                        'Max',
                        style: TextStyle(
                          color: isSelected
                              ? AppConstants.primaryColor
                                  .withValues(alpha: 0.7)
                              : AppConstants.textTertiary(context),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQualitySelector() {
    return Row(
      children: _resolutionOptions.map((res) {
        final isSelected = res == _resolution;
        final label = '${res}p';
        final qualityLabel = switch (res) {
          540 => 'SD',
          720 => 'HD',
          1080 => 'Full HD',
          _ => '',
        };
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: res != _resolutionOptions.last ? 8 : 0,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _resolution = res),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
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
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? AppConstants.primaryColor
                            : AppConstants.textPrimary(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      qualityLabel,
                      style: TextStyle(
                        color: isSelected
                            ? AppConstants.primaryColor
                                .withValues(alpha: 0.7)
                            : AppConstants.textTertiary(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAudioToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppConstants.elevatedSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppConstants.border(context)),
      ),
      child: Row(
        children: [
          Icon(
            _audio
                ? CupertinoIcons.speaker_2_fill
                : CupertinoIcons.speaker_slash_fill,
            color: _audio
                ? AppConstants.primaryColor
                : AppConstants.textTertiary(context),
            size: 22,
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
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _audio
                      ? context.tr('audio_on_desc')
                      : context.tr('audio_off_desc'),
                  style: TextStyle(
                    color: AppConstants.textTertiary(context),
                    fontSize: 12,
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

  Widget _buildCreditSummary() {
    final breakdown = VideoCreditCalculator.breakdown(
      duration: _duration,
      resolution: _resolution,
      audio: _audio,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _canGenerate
            ? AppConstants.primaryColor.withValues(alpha: 0.08)
            : CupertinoColors.destructiveRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _canGenerate
              ? AppConstants.primaryColor.withValues(alpha: 0.3)
              : CupertinoColors.destructiveRed.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.bolt_fill,
            color: _canGenerate
                ? const Color(0xFFF7C84A)
                : CupertinoColors.destructiveRed,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.tr('total_cost')}: $_creditCost ${context.tr('credits_unit')}',
                  style: TextStyle(
                    color: AppConstants.textPrimary(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  breakdown,
                  style: TextStyle(
                    color: AppConstants.textTertiary(context),
                    fontSize: 11,
                  ),
                ),
                if (!_canGenerate) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${context.tr('your_balance')}: ${widget.availableCredits}',
                    style: const TextStyle(
                      color: CupertinoColors.destructiveRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Video oluşturma konfigürasyonu (bottom sheet'ten döner)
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
