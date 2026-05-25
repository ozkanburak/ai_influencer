import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _onboardingSeenKey = 'onboarding_seen';
const _characterStateKey = 'character_state_v1';
const _languageCodeKey = 'language_code_v1';
const _themeModeKey = 'theme_mode_v1';
const _creditsKey = 'user_credits_v1';
const _subscriptionCreditMarkersKey = 'subscription_credit_markers_v1';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

class AppPreferences {
  final SharedPreferences _prefs;

  AppPreferences(this._prefs);

  /// VideoController gibi harici state yöneticileri için doğrudan erişim.
  SharedPreferences get prefs => _prefs;

  bool get onboardingSeen => _prefs.getBool(_onboardingSeenKey) ?? false;

  Future<void> setOnboardingSeen(bool value) {
    return _prefs.setBool(_onboardingSeenKey, value);
  }

  String? get characterStateJson => _prefs.getString(_characterStateKey);

  Future<void> setCharacterStateJson(String value) {
    return _prefs.setString(_characterStateKey, value);
  }

  String? get languageCode => _prefs.getString(_languageCodeKey);

  Future<void> setLanguageCode(String value) {
    return _prefs.setString(_languageCodeKey, value);
  }

  String? get themeMode => _prefs.getString(_themeModeKey);

  Future<void> setThemeMode(String value) {
    return _prefs.setString(_themeModeKey, value);
  }

  int get credits => _prefs.getInt(_creditsKey) ?? 0;

  Future<void> setCredits(int value) {
    return _prefs.setInt(_creditsKey, value);
  }

  String? get subscriptionCreditMarkersJson =>
      _prefs.getString(_subscriptionCreditMarkersKey);

  Future<void> setSubscriptionCreditMarkersJson(String value) {
    return _prefs.setString(_subscriptionCreditMarkersKey, value);
  }
}

final appPreferencesProvider = Provider<AppPreferences>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppPreferences(prefs);
});
