import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OnboardingData(
        title: context.tr('onboarding_title_1'),
        description: context.tr('onboarding_desc_1'),
        image: 'assets/images/onboarding_1.png',
      ),
      OnboardingData(
        title: context.tr('onboarding_title_2'),
        description: context.tr('onboarding_desc_2'),
        image: 'assets/images/onboarding_2.png',
      ),
      OnboardingData(
        title: context.tr('onboarding_title_3'),
        description: context.tr('onboarding_desc_3'),
        image: 'assets/images/onboarding_3.png',
      ),
    ];

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() {
                _currentPage = page;
              });
            },
            itemCount: pages.length,
            itemBuilder: (context, index) {
              return OnboardingPage(data: pages[index]);
            },
          ),
          Positioned(
            bottom: 50,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 8,
                      width: _currentPage == index ? 24 : 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? AppConstants.primaryColor
                            : CupertinoColors.systemGrey.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: CupertinoButton.filled(
                    onPressed: () async {
                      if (_currentPage < pages.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeIn,
                        );
                      } else {
                        await ref
                            .read(appPreferencesProvider)
                            .setOnboardingSeen(true);
                        if (!context.mounted) return;
                        context.push('/paywall');
                      }
                    },
                    child: Text(
                      _currentPage == pages.length - 1
                          ? context.tr('create_your_influencer')
                          : context.tr('next'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingData {
  final String title;
  final String description;
  final String image;

  OnboardingData({
    required this.title,
    required this.description,
    required this.image,
  });
}

class OnboardingPage extends StatelessWidget {
  final OnboardingData data;

  const OnboardingPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: Image.asset(data.image, fit: BoxFit.cover)),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x00000000),
                  const Color(0x33000000),
                  const Color(0xCC000000),
                  const Color(0xFF000000),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.title,
                style: AppConstants.headingStyle.copyWith(
                  fontSize: 32,
                  color: CupertinoColors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                data.description,
                style: AppConstants.bodyStyle.copyWith(
                  color: CupertinoColors.white.withValues(
                    alpha: 0.95,
                  ),
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 160),
            ],
          ),
        ),
      ],
    );
  }
}
