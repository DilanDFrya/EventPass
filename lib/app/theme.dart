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
      'organizer': 'Organizer',
      'organizerSubtitle': 'Event creation, attendance stats, and QR door scanning arrive in Phases 3–4.',
      'phase2Badge': 'Phase 2 • Role Guarded',
      'signIn': 'Sign In',
      'signInSubtitle': 'Sign in to discover events and manage your digital passes.',
      'registerSubtitle': 'Create your EventPass account as an Attendee or Organizer.',
      'createAccount': 'Create Account',
      'noAccountPrompt': "Don't have an account?",
      'haveAccountPrompt': 'Already have an account?',
      'accountRole': 'Account role',
      'roleAttendee': 'Attendee',
      'roleOrganizer': 'Organizer',
      'fullName': 'Full name',
      'departmentOptional': 'Department (optional)',
      'email': 'Email address',
      'password': 'Password',
      'confirmPassword': 'Confirm password',
      'showPassword': 'Show password',
      'hidePassword': 'Hide password',
      'nameRequired': 'Please enter your name.',
      'nameTooShort': 'Name must be at least 2 characters.',
      'emailRequired': 'Please enter your email address.',
      'emailInvalid': 'Enter a valid email address.',
      'passwordRequired': 'Please enter your password.',
      'passwordTooShort': 'Password must be at least 6 characters.',
      'passwordsDoNotMatch': 'Passwords do not match.',
      'editProfile': 'Edit Profile',
      'save': 'Save',
      'cancel': 'Cancel',
      'logout': 'Log Out',
      'logoutConfirmation': 'Are you sure you want to sign out of EventPass?',
      'checkingSession': 'Restoring session...',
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
      'organizer': 'المنظم',
      'organizerSubtitle': 'ستتوفر إدارة الفعاليات والإحصاءات وماسح QR في المرحلتين 3 و4.',
      'phase2Badge': 'المرحلة 2 • محمي بالدور',
      'signIn': 'تسجيل الدخول',
      'signInSubtitle': 'سجّل الدخول لاكتشاف الفعاليات وإدارة تذاكرك الرقمية.',
      'registerSubtitle': 'أنشئ حساب EventPass كحضور أو منظم.',
      'createAccount': 'إنشاء حساب',
      'noAccountPrompt': 'ليس لديك حساب؟',
      'haveAccountPrompt': 'لديك حساب بالفعل؟',
      'accountRole': 'نوع الحساب',
      'roleAttendee': 'حضور',
      'roleOrganizer': 'منظم',
      'fullName': 'الاسم الكامل',
      'departmentOptional': 'القسم (اختياري)',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'confirmPassword': 'تأكيد كلمة المرور',
      'showPassword': 'إظهار كلمة المرور',
      'hidePassword': 'إخفاء كلمة المرور',
      'nameRequired': 'يرجى إدخال اسمك.',
      'nameTooShort': 'يجب أن يكون الاسم حرفين على الأقل.',
      'emailRequired': 'يرجى إدخال بريدك الإلكتروني.',
      'emailInvalid': 'أدخل بريداً إلكترونياً صالحاً.',
      'passwordRequired': 'يرجى إدخال كلمة المرور.',
      'passwordTooShort': 'يجب أن تكون كلمة المرور 6 أحرف على الأقل.',
      'passwordsDoNotMatch': 'كلمتا المرور غير متطابقتين.',
      'editProfile': 'تعديل الملف الشخصي',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'logout': 'تسجيل الخروج',
      'logoutConfirmation': 'هل أنت متأكد من تسجيل الخروج من إيفنت باس؟',
      'checkingSession': 'جارٍ استعادة الجلسة...',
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
      'organizer': 'ڕێکخەر',
      'organizerSubtitle': 'دروستکردنی چالاکی، ئامارەکان و سکانەری QR لە قۆناغی ٣ و ٤ زیاد دەکرێن.',
      'phase2Badge': 'قۆناغی ٢ • پارێزراو بە ڕۆڵ',
      'signIn': 'چوونەژوورەوە',
      'signInSubtitle': 'بچۆ ژوورەوە بۆ دۆزینەوەی چالاکییەکان و بەڕێوەبردنی بلیتەکانت.',
      'registerSubtitle': 'هەژماری ئیڤێنت پاس وەک بەشداربوو یان ڕێکخەر دروست بکە.',
      'createAccount': 'دروستکردنی هەژمار',
      'noAccountPrompt': 'هەژمارت نییە؟',
      'haveAccountPrompt': 'هەژمارت هەیە؟',
      'accountRole': 'ڕۆڵی هەژمار',
      'roleAttendee': 'بەشداربوو',
      'roleOrganizer': 'ڕێکخەر',
      'fullName': 'ناوی تەواو',
      'departmentOptional': 'بەش (ئارەزوومەندانە)',
      'email': 'ئیمەیل',
      'password': 'وشەی نهێنی',
      'confirmPassword': 'دووبارەکردنەوەی وشەی نهێنی',
      'showPassword': 'پیشاندانی وشەی نهێنی',
      'hidePassword': 'شاردنەوەی وشەی نهێنی',
      'nameRequired': 'تکایە ناوەکەت بنووسە.',
      'nameTooShort': 'ناو دەبێت لانیکەم ٢ پیت بێت.',
      'emailRequired': 'تکایە ئیمەیلەکەت بنووسە.',
      'emailInvalid': 'ئیمەیلێکی دروست بنووسە.',
      'passwordRequired': 'تکایە وشەی نهێنی بنووسە.',
      'passwordTooShort': 'وشەی نهێنی دەبێت لانیکەم ٦ پیت بێت.',
      'passwordsDoNotMatch': 'وشە نهێنییەکان یەک ناگرنەوە.',
      'editProfile': 'دەستکاری پڕۆفایل',
      'save': 'پاشەکەوتکردن',
      'cancel': 'پاشگەزبوونەوە',
      'logout': 'چوونەدەرەوە',
      'logoutConfirmation': 'دڵنیایت لە چوونەدەرەوە لە ئیڤێنت پاس؟',
      'checkingSession': 'گەڕاندنەوەی دانیشتن...',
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
  String get organizer => _get('organizer');
  String get organizerSubtitle => _get('organizerSubtitle');
  String get phase2Badge => _get('phase2Badge');
  String get signIn => _get('signIn');
  String get signInSubtitle => _get('signInSubtitle');
  String get registerSubtitle => _get('registerSubtitle');
  String get createAccount => _get('createAccount');
  String get noAccountPrompt => _get('noAccountPrompt');
  String get haveAccountPrompt => _get('haveAccountPrompt');
  String get accountRole => _get('accountRole');
  String get roleAttendee => _get('roleAttendee');
  String get roleOrganizer => _get('roleOrganizer');
  String get fullName => _get('fullName');
  String get departmentOptional => _get('departmentOptional');
  String get email => _get('email');
  String get password => _get('password');
  String get confirmPassword => _get('confirmPassword');
  String get showPassword => _get('showPassword');
  String get hidePassword => _get('hidePassword');
  String get nameRequired => _get('nameRequired');
  String get nameTooShort => _get('nameTooShort');
  String get emailRequired => _get('emailRequired');
  String get emailInvalid => _get('emailInvalid');
  String get passwordRequired => _get('passwordRequired');
  String get passwordTooShort => _get('passwordTooShort');
  String get passwordsDoNotMatch => _get('passwordsDoNotMatch');
  String get editProfile => _get('editProfile');
  String get save => _get('save');
  String get cancel => _get('cancel');
  String get logout => _get('logout');
  String get logoutConfirmation => _get('logoutConfirmation');
  String get checkingSession => _get('checkingSession');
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
