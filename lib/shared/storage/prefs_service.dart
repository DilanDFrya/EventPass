import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists lightweight user preferences such as theme mode and app language.
class PrefsService {
  PrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const String _themeModeKey = 'theme_mode';
  static const String _localeCodeKey = 'locale_code';

  static const List<String> supportedLanguageCodes = ['en', 'ku', 'ar'];

  ThemeMode getThemeMode() {
    final raw = _prefs.getString(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  Locale getLocale() {
    final code = _prefs.getString(_localeCodeKey);
    if (code != null && supportedLanguageCodes.contains(code)) {
      return Locale(code);
    }
    return const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    final code = supportedLanguageCodes.contains(locale.languageCode)
        ? locale.languageCode
        : 'en';
    await _prefs.setString(_localeCodeKey, code);
  }
}

/// Overridden inside [ProviderScope] during app bootstrap.
final prefsServiceProvider = Provider<PrefsService>((ref) {
  throw UnimplementedError(
    'prefsServiceProvider must be overridden in bootstrap().',
  );
});

/// Manages the active [ThemeMode] and persists changes via [PrefsService].
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    return ref.watch(prefsServiceProvider).getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(prefsServiceProvider).setThemeMode(mode);
  }

  Future<void> toggleLightDark({required Brightness currentBrightness}) async {
    final nextMode = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    await setThemeMode(nextMode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Manages the active [Locale] (en / ku / ar) and persists changes.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    return ref.watch(prefsServiceProvider).getLocale();
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    await ref.read(prefsServiceProvider).setLocale(locale);
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
