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
    // Native LaunchScreen ile aynı zemin ve aynı logo boyutu (120pt, ortada):
    // açılış kesintisiz görünür, metin ve gösterge altta belirir.
    return CupertinoPageScaffold(
      backgroundColor: AppConstants.immersiveBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Logonun arkasında yumuşak ışıma
          Center(
            child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppConstants.primaryColor.withValues(alpha: 0.35),
                  AppConstants.primaryColor.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          ),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(120 * 0.2237),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 120,
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            left: 32,
            right: 32,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 56),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - t)),
                    child: child,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (rect) =>
                          AppConstants.accentGradient.createShader(rect),
                      child: const Text(
                        'InstaGen',
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('your_empire_starts_here'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: CupertinoColors.white.withValues(alpha: 0.6),
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const _SplashProgressBar(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// İnce, sonsuz kayan gradyan ilerleme çubuğu.
class _SplashProgressBar extends StatefulWidget {
  const _SplashProgressBar();

  @override
  State<_SplashProgressBar> createState() => _SplashProgressBarState();
}

class _SplashProgressBarState extends State<_SplashProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: 120,
        height: 4,
        child: ColoredBox(
          color: CupertinoColors.white.withValues(alpha: 0.12),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => FractionallySizedBox(
              widthFactor: 0.4,
              alignment: Alignment(-1.6 + 3.2 * _controller.value, 0),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppConstants.accentGradient,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
