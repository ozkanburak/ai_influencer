import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../character_creation/presentation/character_state.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    // Initial delay for splash aesthetic
    await Future.delayed(const Duration(milliseconds: 1500));

    // Supabase sync'in tamamlanmasını bekle (max 4 saniye ek süre).
    // Bu sayede Supabase'den gelen veriler yüklenmeden
    // boş state ile yönlendirme yapılmaz.
    final controller = ref.read(characterControllerProvider.notifier);
    var waited = 0;
    while (!controller.isSupabaseSyncDone && waited < 4000) {
      await Future.delayed(const Duration(milliseconds: 200));
      waited += 200;
    }

    if (mounted) {
      final appPreferences = ref.read(appPreferencesProvider);
      final characterState = ref.read(characterControllerProvider);

      // Existing users with at least one character always continue to main menu.
      if (characterState.characters.isNotEmpty) {
        context.go('/home');
        return;
      }

      if (!appPreferences.onboardingSeen) {
        context.go('/onboarding');
        return;
      }

      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppConstants.background(context),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    width: 120,
                    height: 120,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  context.tr('app_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.textPrimary(context),
                    letterSpacing: -0.6,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: Text(
                    context.tr('your_empire_starts_here'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppConstants.textSecondary(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 42),
                CupertinoActivityIndicator(
                  radius: 16,
                  color: AppConstants.textTertiary(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
