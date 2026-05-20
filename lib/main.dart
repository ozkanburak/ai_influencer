import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'core/app/app_settings.dart';
import 'core/billing/credit_service.dart';
import 'core/billing/revenuecat_service.dart';
import 'core/constants/app_constants.dart';
import 'core/identity/app_identity_service.dart';
import 'core/localization/app_localizations.dart';
import 'core/prompts/prompt_catalog.dart';
import 'core/routing/app_router.dart';
import 'core/services/supabase_service.dart';
import 'core/storage/app_preferences.dart';
import 'core/utils/app_doc_dir.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPreferences = await SharedPreferences.getInstance();
  final appUserId = await AppIdentityService(
    sharedPreferences,
  ).getOrCreateAppUserId();

  // Supabase'i uygulama başlamadan ÖNCE başlat (artık bekleniyor)
  await _initializeSupabase(appUserId: appUserId);

  final promptCatalog = await PromptCatalogLoader.load();
  await AppDocDir.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        promptCatalogProvider.overrideWithValue(promptCatalog),
      ],
      child: const AIInfluencerApp(),
    ),
  );

  unawaited(_initializeOneSignal());
  unawaited(RevenueCatService.configure(appUserId: appUserId));
}

Future<void> _initializeSupabase({required String appUserId}) async {
  try {
    await Supabase.initialize(
      url: 'https://ifzokfxxwybdeqrtjwbh.supabase.co',
      anonKey: 'sb_publishable_wSmKGQno5erQ5q68mvEaEw_Yh2CM0zL',
    );

    // Anonim giriş yap ve user profilini oluştur/garantile
    await SupabaseService.instance.ensureAuthenticated(appUserId: appUserId);
  } catch (e) {
    debugPrint('Supabase init failed: $e');
    // Offline durumda uygulama yine de çalışır, veriler SharedPreferences'a yazılır.
  }
}

Future<void> _initializeOneSignal() async {
  try {
    // Enable verbose logging in debug mode only if needed for troubleshooting.
    // OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

    OneSignal.initialize('f5f6843a-57c4-42bc-8071-9b93fdd8fcdf');

    // Request notification permissions (important for iOS and Android 13+)
    OneSignal.Notifications.requestPermission(true);

    // Register event listeners (optional but useful)
    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      debugPrint(
        'OneSignal: Notification will display in foreground: ${event.notification.jsonRepresentation()}',
      );
    });

    OneSignal.Notifications.addClickListener((event) {
      debugPrint(
        'OneSignal: Notification clicked: ${event.notification.jsonRepresentation()}',
      );
    });
  } catch (e) {
    debugPrint('OneSignal: Initialization failed: $e');
  }
}

class AIInfluencerApp extends ConsumerStatefulWidget {
  const AIInfluencerApp({super.key});

  @override
  ConsumerState<AIInfluencerApp> createState() => _AIInfluencerAppState();
}

class _AIInfluencerAppState extends ConsumerState<AIInfluencerApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrapBillingCredits);
  }

  Future<void> _bootstrapBillingCredits() async {
    try {
      if (!RevenueCatService.isConfigured) {
        await RevenueCatService.configure();
      }
      if (!RevenueCatService.isConfigured) return;

      final customerInfo = await RevenueCatService.getCustomerInfo();
      await ref
          .read(creditServiceProvider.notifier)
          .syncSubscriptionCredits(customerInfo);
    } catch (_) {
      // Keep app launch resilient even when billing sync is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = ref.watch(appSettingsProvider);

    return CupertinoApp.router(
      debugShowCheckedModeBanner: false,
      title: 'InstaGen',
      locale: appSettings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
      ],
      theme: CupertinoThemeData(
        brightness: appSettings.brightness,
        primaryColor: AppConstants.primaryColor,
        primaryContrastingColor: CupertinoColors.white,
        scaffoldBackgroundColor: AppConstants.backgroundColor,
        barBackgroundColor: AppConstants.chromeBackgroundColor,
        textTheme: const CupertinoTextThemeData(
          primaryColor: AppConstants.primaryColor,
          textStyle: TextStyle(color: AppConstants.textColor),
          actionTextStyle: TextStyle(
            color: AppConstants.primaryColor,
            fontWeight: FontWeight.w600,
          ),
          navTitleTextStyle: TextStyle(
            color: AppConstants.textColor,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          navLargeTitleTextStyle: TextStyle(
            color: AppConstants.textColor,
            fontSize: 34,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      routerConfig: goRouter,
    );
  }
}
