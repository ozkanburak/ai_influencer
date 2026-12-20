import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/widgets/gradient_button.dart';

/// v1.1 onboarding: 3 sayfa, her zaman koyu tema.
/// 1) Değer önerisi  2) 3 adımda nasıl çalışır  3) Neler kazanırsın
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _pageCount = 3;

  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await ref.read(appPreferencesProvider).setOnboardingSeen(true);
    if (!mounted) return;
    _finishing = false;
    context.push('/paywall');
  }

  void _next() {
    if (_currentPage < _pageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _pageCount - 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CupertinoPageScaffold(
        backgroundColor: AppConstants.immersiveBackground,
        child: Stack(
          children: [
            PageView(
              controller: _pageController,
              onPageChanged: (page) {
                HapticFeedback.selectionClick();
                setState(() => _currentPage = page);
              },
              children: [
                _OnboardingPage(
                  image: 'assets/images/onboarding_1.png',
                  eyebrow: context.tr('ob_eyebrow_1'),
                  title: context.tr('ob_title_1'),
                  description: context.tr('ob_desc_1'),
                ),
                _OnboardingPage(
                  image: 'assets/images/onboarding_1.png',
                  variant: _ImageVariant.blurred,
                  eyebrow: context.tr('ob_eyebrow_2'),
                  title: context.tr('ob_title_2'),
                  bottom: _StepList(
                    steps: [
                      _StepData(
                        icon: CupertinoIcons.person_crop_circle_badge_plus,
                        title: context.tr('ob_step_1_title'),
                        subtitle: context.tr('ob_step_1_desc'),
                      ),
                      _StepData(
                        icon: CupertinoIcons.wand_stars,
                        title: context.tr('ob_step_2_title'),
                        subtitle: context.tr('ob_step_2_desc'),
                      ),
                      _StepData(
                        icon: CupertinoIcons.square_arrow_up,
                        title: context.tr('ob_step_3_title'),
                        subtitle: context.tr('ob_step_3_desc'),
                      ),
                    ],
                  ),
                ),
                _OnboardingPage(
                  image: 'assets/images/onboarding_1.png',
                  variant: _ImageVariant.closeUp,
                  eyebrow: context.tr('ob_eyebrow_3'),
                  title: context.tr('ob_title_3'),
                  bottom: _BenefitList(
                    items: [
                      context.tr('ob_benefit_1'),
                      context.tr('ob_benefit_2'),
                      context.tr('ob_benefit_3'),
                    ],
                  ),
                ),
              ],
            ),

            // Üst bar: ilerleme çubukları + Atla
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: List.generate(_pageCount, (index) {
                          final active = index <= _currentPage;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.only(right: 6),
                              height: 4,
                              decoration: BoxDecoration(
                                gradient: active
                                    ? AppConstants.accentGradient
                                    : null,
                                color: active
                                    ? null
                                    : CupertinoColors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedOpacity(
                      opacity: isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(44, 36),
                        onPressed: isLast ? null : _finish,
                        child: Text(
                          context.tr('skip'),
                          style: TextStyle(
                            color: CupertinoColors.white.withValues(
                              alpha: 0.85,
                            ),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Alt CTA
            Positioned(
              left: 20,
              right: 20,
              bottom: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 16),
                child: GradientButton(
                  label: isLast
                      ? context.tr('create_your_influencer')
                      : context.tr('next'),
                  trailingIcon: CupertinoIcons.arrow_right,
                  onPressed: _next,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ImageVariant { normal, blurred, closeUp }

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    this.variant = _ImageVariant.normal,
    required this.eyebrow,
    required this.title,
    this.description,
    this.bottom,
  });

  final String image;
  final _ImageVariant variant;
  final String eyebrow;
  final String title;
  final String? description;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final imageHeight = size.height * 0.58;

    return Stack(
      children: [
        // Görsel + koyu zemine yumuşak geçiş
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: imageHeight,
          child: ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [CupertinoColors.white, Color(0x00FFFFFF)],
              stops: [0.62, 1.0],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: _buildOnboardingImage(image, variant),
          ),
        ),
        // Üstte durum çubuğu okunurluğu için hafif karartma
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppConstants.immersiveBackground.withValues(alpha: 0.55),
                    AppConstants.immersiveBackground.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Metin içeriği
        Positioned(
          left: 24,
          right: 24,
          bottom: 0,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _GradientText(
                  eyebrow.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 32,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    description!,
                    style: TextStyle(
                      color: CupertinoColors.white.withValues(alpha: 0.72),
                      fontSize: 17,
                      height: 1.4,
                    ),
                  ),
                ],
                if (bottom != null) ...[const SizedBox(height: 20), bottom!],
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Widget _buildOnboardingImage(String image, _ImageVariant variant) {
  final img = Image.asset(image, fit: BoxFit.cover);
  switch (variant) {
    case _ImageVariant.normal:
      return img;
    case _ImageVariant.blurred:
      return Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Transform.scale(scale: 1.15, child: img),
          ),
          ColoredBox(
            color: AppConstants.immersiveBackground.withValues(alpha: 0.35),
          ),
        ],
      );
    case _ImageVariant.closeUp:
      return ClipRect(
        child: Transform.scale(
          scale: 1.7,
          alignment: const Alignment(0, -0.45),
          child: img,
        ),
      );
  }
}

class _StepData {
  const _StepData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

class _StepList extends StatelessWidget {
  const _StepList({required this.steps});

  final List<_StepData> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppConstants.immersiveSurface.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
              border: Border.all(color: AppConstants.immersiveBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: AppConstants.accentGradient,
                    borderRadius: BorderRadius.circular(AppConstants.radiusS),
                  ),
                  child: Icon(
                    steps[i].icon,
                    color: CupertinoColors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ${steps[i].title}',
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].subtitle,
                        style: TextStyle(
                          color: CupertinoColors.white.withValues(alpha: 0.62),
                          fontSize: 13.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i < steps.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _BenefitList extends StatelessWidget {
  const _BenefitList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    gradient: AppConstants.accentGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.checkmark,
                    color: CupertinoColors.white,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GradientText extends StatelessWidget {
  const _GradientText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => AppConstants.accentGradient.createShader(
        Rect.fromLTWH(0, 0, rect.width, rect.height),
      ),
      child: Text(text, style: style.copyWith(color: CupertinoColors.white)),
    );
  }
}
