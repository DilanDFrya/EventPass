import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Brand themes (Light & Dark) for EventPass using Material 3.
class AppTheme {
  AppTheme._();

  static const Color _seedColor = Color(0xFF4F46E5);

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isDark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
      ),
    );
  }
}

/// Localization & RTL/LTR configuration for English (LTR), Kurdish (RTL), and
/// Arabic (RTL). Full translation tables are expanded in Phase 6.
class AppLocalizationConfig {
  AppLocalizationConfig._();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ku'),
    Locale('ar'),
  ];

  static const Set<String> _rtlLanguageCodes = {'ar', 'ku', 'ckb', 'fa', 'he'};

  static bool isRtl(Locale locale) {
    return _rtlLanguageCodes.contains(locale.languageCode);
  }

  static TextDirection textDirectionFor(Locale locale) {
    return isRtl(locale) ? TextDirection.rtl : TextDirection.ltr;
  }

  static const List<LocalizationsDelegate<dynamic>> delegates = [
    AppLocalizations.delegate,
    _FallbackMaterialLocalizationsDelegate(),
    _FallbackWidgetsLocalizationsDelegate(),
    _FallbackCupertinoLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];
}

/// Minimal app string lookup for Phase 1 shell, theme, and language controls.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const Map<String, Map<String, String>> _strings = {
    'en': {
      'appName': 'EventPass',
      'discover': 'Discover',
      'myTickets': 'My Tickets',
      'profile': 'Profile',
      'discoverSubtitle': 'Upcoming campus events and workshops will appear here in Phase 3.',
      'ticketsSubtitle': 'Your booked passes and offline QR codes will appear here in Phase 4.',
      'profileSubtitle': 'Authentication, role access, and profile editing arrive in Phase 2.',
      'appearance': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'language': 'Language',
      'english': 'English (LTR)',
      'kurdish': 'کوردی (RTL)',
      'arabic': 'العربية (RTL)',
      'toggleTheme': 'Toggle theme',
      'phaseBadge': 'Phase 1 • Core Foundation',
      'foundationReady': 'Foundation Ready',
      'foundationDescription': 'Riverpod, GoRouter, SharedPreferences, theming, and RTL/LTR localization are wired up.',
      'offlineBannerDefault': 'You are offline. Showing cached data.',
      'pendingSync': 'Pending sync',
    },
    'ar': {
      'appName': 'إيفنت باس',
      'discover': 'اكتشف',
      'myTickets': 'تذاكري',
      'profile': 'الملف الشخصي',
      'discoverSubtitle': 'ستظهر الفعاليات وورش العمل الجامعية القادمة هنا في المرحلة 3.',
      'ticketsSubtitle': 'ستظهر تذاكرك المحجوزة ورموز QR دون اتصال هنا في المرحلة 4.',
      'profileSubtitle': 'ستتوفر المصادقة وصلاحيات الأدوار وتعديل الملف الشخصي في المرحلة 2.',
      'appearance': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'language': 'اللغة',
      'english': 'English (LTR)',
      'kurdish': 'کوردی (RTL)',
      'arabic': 'العربية (RTL)',
      'toggleTheme': 'تبديل المظهر',
      'phaseBadge': 'المرحلة 1 • الأساسيات',
      'foundationReady': 'الأساس جاهز',
      'foundationDescription': 'تم إعداد Riverpod و GoRouter و SharedPreferences والسمات ودعم RTL/LTR.',
      'offlineBannerDefault': 'أنت غير متصل بالإنترنت. يتم عرض البيانات المخزنة.',
      'pendingSync': 'بانتظار المزامنة',
    },
    'ku': {
      'appName': 'ئیڤێنت پاس',
      'discover': 'گەڕان',
      'myTickets': 'بلیتەکانم',
      'profile': 'پڕۆفایل',
      'discoverSubtitle': 'چالاکی و وۆرکشۆپە داهاتووەکانی زانکۆ لە قۆناغی ٣ لێرە دەردەکەون.',
      'ticketsSubtitle': 'بلیتە حجزکراوەکان و کۆدی QRی ئۆفلاین لە قۆناغی ٤ لێرە دەردەکەون.',
      'profileSubtitle': 'چوونەژوورەوە، ڕۆڵەکان و دەستکاری پڕۆفایل لە قۆناغی ٢ زیاد دەکرێن.',
      'appearance': 'ڕووکار',
      'themeSystem': 'سیستەم',
      'themeLight': 'ڕووناک',
      'themeDark': 'تاریک',
      'language': 'زمان',
      'english': 'English (LTR)',
      'kurdish': 'کوردی (RTL)',
      'arabic': 'العربية (RTL)',
      'toggleTheme': 'گۆڕینی ڕووکار',
      'phaseBadge': 'قۆناغی ١ • بنچینە',
      'foundationReady': 'بنچینە ئامادەیە',
      'foundationDescription': 'Riverpod و GoRouter و SharedPreferences و ڕووکار و پشتگیری RTL/LTR ئامادە کراون.',
      'offlineBannerDefault': 'تۆ ئۆفلاینیت. داتای خەزنکراو پیشان دەدرێت.',
      'pendingSync': 'چاوەڕێی هاوکاتکردن',
    },
  };

  String _get(String key) {
    final table = _strings[locale.languageCode] ?? _strings['en']!;
    return table[key] ?? _strings['en']![key] ?? key;
  }

  String get appName => _get('appName');
  String get discover => _get('discover');
  String get myTickets => _get('myTickets');
  String get profile => _get('profile');
  String get discoverSubtitle => _get('discoverSubtitle');
  String get ticketsSubtitle => _get('ticketsSubtitle');
  String get profileSubtitle => _get('profileSubtitle');
  String get appearance => _get('appearance');
  String get themeSystem => _get('themeSystem');
  String get themeLight => _get('themeLight');
  String get themeDark => _get('themeDark');
  String get language => _get('language');
  String get english => _get('english');
  String get kurdish => _get('kurdish');
  String get arabic => _get('arabic');
  String get toggleTheme => _get('toggleTheme');
  String get phaseBadge => _get('phaseBadge');
  String get foundationReady => _get('foundationReady');
  String get foundationDescription => _get('foundationDescription');
  String get offlineBannerDefault => _get('offlineBannerDefault');
  String get pendingSync => _get('pendingSync');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizationConfig.supportedLocales.any(
      (supported) => supported.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Provides RTL Material localizations for Kurdish ('ku') which is not bundled
/// in Flutter's default [GlobalMaterialLocalizations].
class _FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    return GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
  }

  @override
  bool shouldReload(_FallbackMaterialLocalizationsDelegate old) => false;
}

/// Provides RTL Widgets localizations for Kurdish ('ku').
class _FallbackWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const _FallbackWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<WidgetsLocalizations> load(Locale locale) {
    return GlobalWidgetsLocalizations.delegate.load(const Locale('ar'));
  }

  @override
  bool shouldReload(_FallbackWidgetsLocalizationsDelegate old) => false;
}

/// Provides RTL Cupertino localizations for Kurdish ('ku').
class _FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    return GlobalCupertinoLocalizations.delegate.load(const Locale('ar'));
  }

  @override
  bool shouldReload(_FallbackCupertinoLocalizationsDelegate old) => false;
}
