import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/app_preferences.dart';

enum AppThemeMode { dark, light }

class AppSettingsState {
  const AppSettingsState({required this.languageCode, required this.themeMode});

  final String languageCode;
  final AppThemeMode themeMode;

  Locale get locale => Locale(languageCode);
  Brightness get brightness =>
      themeMode == AppThemeMode.dark ? Brightness.dark : Brightness.light;
  bool get isDarkMode => themeMode == AppThemeMode.dark;

  AppSettingsState copyWith({String? languageCode, AppThemeMode? themeMode}) {
    return AppSettingsState(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class AppSettingsController extends Notifier<AppSettingsState> {
  static const supportedLanguageCodes = [
    'en',
    'tr',
    'de',
    'ru',
    'fr',
    'it',
    'pt',
  ];

  static String _resolveInitialLanguage(String? saved) {
    if (saved != null && supportedLanguageCodes.contains(saved)) {
      return saved;
    }

    // Default to English for the first opening to provide a global experience.
    return 'en';
  }

  AppPreferences get _preferences => ref.read(appPreferencesProvider);

  @override
  AppSettingsState build() {
    return AppSettingsState(
      languageCode: _resolveInitialLanguage(_preferences.languageCode),
      themeMode: _preferences.themeMode == 'light'
          ? AppThemeMode.light
          : AppThemeMode.dark,
    );
  }

  Future<void> setLanguage(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode)) return;
    state = state.copyWith(languageCode: languageCode);
    await _preferences.setLanguageCode(languageCode);
  }

  Future<void> setDarkMode(bool isDarkMode) async {
    final nextMode = isDarkMode ? AppThemeMode.dark : AppThemeMode.light;
    state = state.copyWith(themeMode: nextMode);
    await _preferences.setThemeMode(isDarkMode ? 'dark' : 'light');
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettingsState>(
      AppSettingsController.new,
    );
