import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Brand themes (Light & Dark) for EventPass using a modern, high-contrast
/// Material 3 design system inspired by contemporary digital ticketing apps.
class AppTheme {
  AppTheme._();

  static const Color brandIndigo = Color(0xFF4F46E5);
  static const Color brandViolet = Color(0xFF7C3AED);
  static const Color brandPink = Color(0xFFEC4899);
  static const Color brandEmerald = Color(0xFF10B981);
  static const Color brandAmber = Color(0xFFF59E0B);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandIndigo, brandViolet],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient heroDarkGradient = LinearGradient(
    colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scaffoldBg =
        isDark ? const Color(0xFF090B14) : const Color(0xFFF5F6FA);
    final cardBg = isDark
        ? const Color(0xFF131726).withValues(alpha: 0.88)
        : Colors.white.withValues(alpha: 0.92);
    final inputBg = isDark
        ? const Color(0xFF1A1F33).withValues(alpha: 0.85)
        : const Color(0xFFF1F3F9);
    final borderColor = isDark
        ? const Color(0xFF28304A)
        : const Color(0xFFE2E6F0);
    final navBg = isDark ? const Color(0xFF0E1220) : const Color(0xFFFFFFFF);

    final baseScheme = ColorScheme.fromSeed(
      seedColor: brandIndigo,
      brightness: brightness,
    );
    final colorScheme = baseScheme.copyWith(
      primary: isDark ? const Color(0xFF818CF8) : brandIndigo,
      onPrimary: isDark ? const Color(0xFF0B0E1A) : Colors.white,
      primaryContainer:
          isDark ? const Color(0xFF23254D) : const Color(0xFFE8E9FF),
      onPrimaryContainer:
          isDark ? const Color(0xFFE0E7FF) : const Color(0xFF312E81),
      secondary: isDark ? const Color(0xFFA78BFA) : brandViolet,
      secondaryContainer:
          isDark ? const Color(0xFF1D243B) : const Color(0xFFEEF0F8),
      onSecondaryContainer:
          isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B),
      surface: scaffoldBg,
      surfaceContainerLow: cardBg,
      surfaceContainer: isDark ? const Color(0xFF111524) : const Color(0xFFF8F9FD),
      surfaceContainerHigh: cardBg,
      surfaceContainerHighest: inputBg,
      outlineVariant: borderColor,
      onSurface: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
      onSurfaceVariant:
          isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
    );

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;
    final textTheme = baseTextTheme.copyWith(
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        color: colorScheme.onSurface,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: colorScheme.onSurface,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: colorScheme.onSurface,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colorScheme.onSurface,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        height: 1.4,
        color: colorScheme.onSurface,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: BorderSide(color: borderColor),
        backgroundColor: cardBg,
        selectedColor: colorScheme.primaryContainer,
        labelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          elevation: 0,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          side: BorderSide(color: borderColor, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brandIndigo,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: navBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: isSelected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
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
      'categoryTech': 'Tech',
      'categorySports': 'Sports',
      'categoryWorkshops': 'Workshops',
      'categorySeminars': 'Seminars',
      'allCategories': 'All',
      'searchEventsHint': 'Search events, venues, topics...',
      'clearSearch': 'Clear search',
      'clearFilters': 'Clear filters',
      'filterAllDates': 'Any date',
      'filterToday': 'Today',
      'filterThisWeek': 'This week',
      'filterThisMonth': 'This month',
      'availableOnly': 'Available only',
      'noEventsFound': 'No matching events',
      'noEventsHint': 'Try changing your search or clearing active filters.',
      'retry': 'Retry',
      'soldOut': 'Sold Out',
      'eventCancelled': 'Cancelled',
      'eventDetails': 'Event Details',
      'dateAndTime': 'Date & Time',
      'venue': 'Venue',
      'organizedBy': 'Organized by',
      'seatAvailability': 'Seat availability',
      'aboutEvent': 'About this event',
      'bookTicket': 'Book Ticket',
      'bookingComingPhase4': 'Ticket booking & QR codes arrive in Phase 4.',
      'organizerDashboard': 'Organizer Dashboard',
      'createEvent': 'Create Event',
      'editEvent': 'Edit Event',
      'cancelEvent': 'Cancel Event',
      'cancelEventConfirm': 'Mark this event as cancelled? Attendees will no longer see it in the default feed.',
      'deleteEvent': 'Delete Event',
      'deleteEventConfirm': 'Permanently delete this event? This action cannot be undone.',
      'confirm': 'Confirm',
      'delete': 'Delete',
      'clear': 'Clear',
      'publishEvent': 'Publish Event',
      'saveChanges': 'Save Changes',
      'eventTitle': 'Event title',
      'category': 'Category',
      'endTimeOptional': 'End time (optional)',
      'capacity': 'Capacity',
      'bannerUrlOptional': 'Banner image URL (optional)',
      'description': 'Description',
      'dangerZone': 'Event status & removal',
      'fieldRequired': 'This field is required.',
      'fieldTooShort': 'Enter at least 2 characters.',
      'titleTooShort': 'Title must be at least 3 characters.',
      'descriptionTooShort': 'Description must be at least 10 characters.',
      'capacityInvalid': 'Enter a valid capacity of at least 1.',
      'endTimeAfterStartError': 'End time must be after the start time.',
      'eventCreatedNotice': 'Event published successfully.',
      'eventUpdatedNotice': 'Event updated successfully.',
      'eventCancelledNotice': 'Event marked as cancelled.',
      'eventDeletedNotice': 'Event deleted.',
      'actionFailed': 'Could not complete action. Please try again.',
      'totalEvents': 'Total',
      'activeEvents': 'Active',
      'bookedSeats': 'Booked',
      'myEvents': 'Your Events',
      'noOrganizerEvents': 'You have not created any events yet. Tap Create Event to get started.',
      'upcomingTickets': 'Upcoming',
      'pastTickets': 'Past',
      'noUpcomingTickets': 'No upcoming tickets',
      'noPastTickets': 'No past tickets',
      'browseEventsToBook': 'Browse events in Discover and book your first pass.',
      'cancelBooking': 'Cancel Booking',
      'cancelBookingConfirm': 'Cancel your reservation and release your seat?',
      'bookingCancelledNotice': 'Booking cancelled and seat released.',
      'ticketBookedNotice': 'Ticket booked! Your QR pass is ready.',
      'viewQrPass': 'View QR',
      'ticketQrPass': 'Digital Ticket Pass',
      'showQrAtDoor': 'Show this QR code at the event entrance for check-in.',
      'statusBooked': 'Booked',
      'statusCheckedIn': 'Checked In',
      'statusCancelled': 'Cancelled',
      'checkedInAtLabel': 'Checked in',
      'doorScanner': 'Door Scanner',
      'scanQr': 'Scan QR',
      'toggleTorch': 'Toggle flash',
      'switchCamera': 'Switch camera',
      'enterCodeManually': 'Enter code manually',
      'validateTicket': 'Validate',
      'cameraUnavailable': 'Camera unavailable',
      'useManualEntryHint': 'Grant camera permission or enter the ticket code manually.',
      'pointCameraAtQr': 'Point the camera at an attendee QR ticket.',
      'scanError': 'Scan error',
      'scanCheckedInTitle': 'Checked In!',
      'scanDuplicateTitle': 'Already Checked In',
      'scanCancelledTitle': 'Ticket Cancelled',
      'scanInvalidTitle': 'Invalid Ticket',
      'liveCheckInProgress': 'Live check-in progress',
      'pendingSyncChanges': 'Pending changes waiting to sync.',
      'syncNow': 'Sync',
      'biometricScannerReason': 'Verify your identity to unlock the Organizer QR Scanner.',
      'verifyingIdentity': 'Verifying identity...',
      'scannerLockedTitle': 'Scanner Locked',
      'scannerLockedSubtitle': 'Use Fingerprint or Face ID to access door check-in scanning.',
      'unlockScanner': 'Unlock Scanner',
      'eventBanner': 'Event banner photo',
      'camera': 'Camera',
      'gallery': 'Gallery',
      'takePhoto': 'Take photo',
      'chooseFromGallery': 'Choose from gallery',
      'photoUploadedNotice': 'Photo uploaded successfully.',
      'openSettings': 'Settings',
      'shareEventLink': 'Copy event link',
      'linkCopiedNotice': 'Event link copied to clipboard.',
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
      'categoryTech': 'تقنية',
      'categorySports': 'رياضة',
      'categoryWorkshops': 'ورش عمل',
      'categorySeminars': 'ندوات',
      'allCategories': 'الكل',
      'searchEventsHint': 'ابحث عن فعاليات أو أماكن...',
      'clearSearch': 'مسح البحث',
      'clearFilters': 'مسح الفلاتر',
      'filterAllDates': 'أي تاريخ',
      'filterToday': 'اليوم',
      'filterThisWeek': 'هذا الأسبوع',
      'filterThisMonth': 'هذا الشهر',
      'availableOnly': 'المتاح فقط',
      'noEventsFound': 'لا توجد فعاليات مطابقة',
      'noEventsHint': 'جرّب تغيير البحث أو إزالة الفلاتر.',
      'retry': 'إعادة المحاولة',
      'soldOut': 'مكتمل',
      'eventCancelled': 'ملغى',
      'eventDetails': 'تفاصيل الفعالية',
      'dateAndTime': 'التاريخ والوقت',
      'venue': 'المكان',
      'organizedBy': 'بتنظيم',
      'seatAvailability': 'المقاعد المتاحة',
      'aboutEvent': 'حول الفعالية',
      'bookTicket': 'احجز تذكرة',
      'bookingComingPhase4': 'حجز التذاكر ورموز QR ستتوفر في المرحلة 4.',
      'organizerDashboard': 'لوحة المنظم',
      'createEvent': 'إنشاء فعالية',
      'editEvent': 'تعديل الفعالية',
      'cancelEvent': 'إلغاء الفعالية',
      'cancelEventConfirm': 'هل تريد وضع هذه الفعالية كملغاة؟',
      'deleteEvent': 'حذف الفعالية',
      'deleteEventConfirm': 'هل تريد حذف هذه الفعالية نهائياً؟ لا يمكن التراجع.',
      'confirm': 'تأكيد',
      'delete': 'حذف',
      'clear': 'مسح',
      'publishEvent': 'نشر الفعالية',
      'saveChanges': 'حفظ التغييرات',
      'eventTitle': 'عنوان الفعالية',
      'category': 'التصنيف',
      'endTimeOptional': 'وقت الانتهاء (اختياري)',
      'capacity': 'السعة',
      'bannerUrlOptional': 'رابط صورة الغلاف (اختياري)',
      'description': 'الوصف',
      'dangerZone': 'حالة الفعالية والحذف',
      'fieldRequired': 'هذا الحقل مطلوب.',
      'fieldTooShort': 'أدخل حرفين على الأقل.',
      'titleTooShort': 'يجب أن يكون العنوان 3 أحرف على الأقل.',
      'descriptionTooShort': 'يجب أن يكون الوصف 10 أحرف على الأقل.',
      'capacityInvalid': 'أدخل سعة صالحة لا تقل عن 1.',
      'endTimeAfterStartError': 'يجب أن يكون وقت الانتهاء بعد وقت البداية.',
      'eventCreatedNotice': 'تم نشر الفعالية بنجاح.',
      'eventUpdatedNotice': 'تم تحديث الفعالية بنجاح.',
      'eventCancelledNotice': 'تم إلغاء الفعالية.',
      'eventDeletedNotice': 'تم حذف الفعالية.',
      'actionFailed': 'تعذر إتمام الإجراء. حاول مرة أخرى.',
      'totalEvents': 'الإجمالي',
      'activeEvents': 'نشطة',
      'bookedSeats': 'محجوزة',
      'myEvents': 'فعالياتك',
      'noOrganizerEvents': 'لم تنشئ أي فعاليات بعد. اضغط إنشاء فعالية للبدء.',
      'upcomingTickets': 'القادمة',
      'pastTickets': 'السابقة',
      'noUpcomingTickets': 'لا توجد تذاكر قادمة',
      'noPastTickets': 'لا توجد تذاكر سابقة',
      'browseEventsToBook': 'تصفح الفعاليات واحجز تذكرتك الأولى.',
      'cancelBooking': 'إلغاء الحجز',
      'cancelBookingConfirm': 'هل تريد إلغاء الحجز وإتاحة المقعد؟',
      'bookingCancelledNotice': 'تم إلغاء الحجز وإتاحة المقعد.',
      'ticketBookedNotice': 'تم حجز التذكرة! رمز QR جاهز.',
      'viewQrPass': 'عرض QR',
      'ticketQrPass': 'تذكرة الدخول الرقمية',
      'showQrAtDoor': 'اعرض رمز QR عند مدخل الفعالية لتسجيل الدخول.',
      'statusBooked': 'محجوز',
      'statusCheckedIn': 'تم الدخول',
      'statusCancelled': 'ملغى',
      'checkedInAtLabel': 'وقت الدخول',
      'doorScanner': 'ماسح المدخل',
      'scanQr': 'مسح QR',
      'toggleTorch': 'تشغيل الفلاش',
      'switchCamera': 'تبديل الكاميرا',
      'enterCodeManually': 'إدخال الرمز يدوياً',
      'validateTicket': 'تحقق',
      'cameraUnavailable': 'الكاميرا غير متاحة',
      'useManualEntryHint': 'اسمح بالوصول للكاميرا أو أدخل الرمز يدوياً.',
      'pointCameraAtQr': 'وجّه الكاميرا نحو رمز QR الخاص بالتذكرة.',
      'scanError': 'خطأ في المسح',
      'scanCheckedInTitle': 'تم تسجيل الدخول!',
      'scanDuplicateTitle': 'تم تسجيل الدخول مسبقاً',
      'scanCancelledTitle': 'تذكرة ملغاة',
      'scanInvalidTitle': 'تذكرة غير صالحة',
      'liveCheckInProgress': 'تقدم تسجيل الدخول المباشر',
      'pendingSyncChanges': 'تغييرات معلّقة بانتظار المزامنة.',
      'syncNow': 'مزامنة',
      'biometricScannerReason': 'تحقق من هويتك لفتح ماسح QR الخاص بالمنظم.',
      'verifyingIdentity': 'جارٍ التحقق من الهوية...',
      'scannerLockedTitle': 'الماسح مقفل',
      'scannerLockedSubtitle': 'استخدم البصمة أو Face ID للوصول إلى ماسح تسجيل الدخول.',
      'unlockScanner': 'فتح الماسح',
      'eventBanner': 'صورة غلاف الفعالية',
      'camera': 'الكاميرا',
      'gallery': 'المعرض',
      'takePhoto': 'التقاط صورة',
      'chooseFromGallery': 'اختيار من المعرض',
      'photoUploadedNotice': 'تم رفع الصورة بنجاح.',
      'openSettings': 'الإعدادات',
      'shareEventLink': 'نسخ رابط الفعالية',
      'linkCopiedNotice': 'تم نسخ رابط الفعالية.',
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
      'categoryTech': 'تەکنەلۆژیا',
      'categorySports': 'وەرزش',
      'categoryWorkshops': 'وۆرکشۆپ',
      'categorySeminars': 'سیمینار',
      'allCategories': 'هەموو',
      'searchEventsHint': 'بگەڕێ بۆ چالاکی یان شوێن...',
      'clearSearch': 'سڕینەوەی گەڕان',
      'clearFilters': 'لابردنی فلتەرەکان',
      'filterAllDates': 'هەر کاتێک',
      'filterToday': 'ئەمڕۆ',
      'filterThisWeek': 'ئەم هەفتەیە',
      'filterThisMonth': 'ئەم مانگە',
      'availableOnly': 'تەنها بەردەستەکان',
      'noEventsFound': 'هیچ چالاکییەک نەدۆزرایەوە',
      'noEventsHint': 'هەوڵبدە گەڕان یان فلتەرەکان بگۆڕیت.',
      'retry': 'دووبارە هەوڵدان',
      'soldOut': 'تەواو بوو',
      'eventCancelled': 'هەڵوەشێنرایەوە',
      'eventDetails': 'وردەکاری چالاکی',
      'dateAndTime': 'بەروار و کات',
      'venue': 'شوێن',
      'organizedBy': 'ڕێکخەر',
      'seatAvailability': 'کورسی بەردەست',
      'aboutEvent': 'دەربارەی چالاکی',
      'bookTicket': 'حجزکردنی بلیت',
      'bookingComingPhase4': 'حجزکردنی بلیت و کۆدی QR لە قۆناغی ٤ دێن.',
      'organizerDashboard': 'داشبۆردی ڕێکخەر',
      'createEvent': 'دروستکردنی چالاکی',
      'editEvent': 'دەستکاری چالاکی',
      'cancelEvent': 'هەڵوەشاندنەوەی چالاکی',
      'cancelEventConfirm': 'ئەم چالاکییە وەک هەڵوەشێنراوە دیاری بکرێت؟',
      'deleteEvent': 'سڕینەوەی چالاکی',
      'deleteEventConfirm': 'ئەم چالاکییە بەتەواوی بسڕدرێتەوە؟ گەڕانەوەی نییە.',
      'confirm': 'دڵنیاکردنەوە',
      'delete': 'سڕینەوە',
      'clear': 'پاککردنەوە',
      'publishEvent': 'بڵاوکردنەوەی چالاکی',
      'saveChanges': 'پاشەکەوتکردن',
      'eventTitle': 'ناونیشانی چالاکی',
      'category': 'پۆل',
      'endTimeOptional': 'کاتی تەواوبوون (ئارەزوومەندانە)',
      'capacity': 'توانای شوێن',
      'bannerUrlOptional': 'بەستەری وێنە (ئارەزوومەندانە)',
      'description': 'وەسف',
      'dangerZone': 'دۆخی چالاکی و سڕینەوە',
      'fieldRequired': 'ئەم خانەیە پێویستە.',
      'fieldTooShort': 'لانیکەم ٢ پیت بنووسە.',
      'titleTooShort': 'ناونیشان دەبێت لانیکەم ٣ پیت بێت.',
      'descriptionTooShort': 'وەسف دەبێت لانیکەم ١٠ پیت بێت.',
      'capacityInvalid': 'ژمارەیەکی دروست بنووسە (لانیکەم ١).',
      'endTimeAfterStartError': 'کاتی تەواوبوون دەبێت دوای کاتی دەستپێکردن بێت.',
      'eventCreatedNotice': 'چالاکییەکە بە سەرکەوتوویی بڵاوکرایەوە.',
      'eventUpdatedNotice': 'چالاکییەکە نوێکرایەوە.',
      'eventCancelledNotice': 'چالاکییەکە هەڵوەشێنرایەوە.',
      'eventDeletedNotice': 'چالاکییەکە سڕایەوە.',
      'actionFailed': 'کارەکە سەرکەوتوو نەبوو. تکایە دووبارە هەوڵبدە.',
      'totalEvents': 'کۆی گشتی',
      'activeEvents': 'چالاک',
      'bookedSeats': 'حجزکراو',
      'myEvents': 'چالاکییەکانت',
      'noOrganizerEvents': 'هێشتا هیچ چالاکییەکت دروست نەکردووە.',
      'upcomingTickets': 'داهاتوو',
      'pastTickets': 'پێشوو',
      'noUpcomingTickets': 'هیچ بلیتێکی داهاتوو نییە',
      'noPastTickets': 'هیچ بلیتێکی پێشوو نییە',
      'browseEventsToBook': 'سەیری چالاکییەکان بکە و یەکەم بلیتت حجز بکە.',
      'cancelBooking': 'هەڵوەشاندنەوەی حجز',
      'cancelBookingConfirm': 'حجزەکەت هەڵبوەشێتەوە و کورسییەکە بەتاڵ بکرێت؟',
      'bookingCancelledNotice': 'حجزەکە هەڵوەشێنرایەوە.',
      'ticketBookedNotice': 'بلیت حجز کرا! کۆدی QR ئامادەیە.',
      'viewQrPass': 'بینینی QR',
      'ticketQrPass': 'بلیتی دیجیتاڵی',
      'showQrAtDoor': 'ئەم کۆدی QRە لە دەرگای چوونەژوورەوە پیشان بدە.',
      'statusBooked': 'حجزکراو',
      'statusCheckedIn': 'هاتووەتە ژوورەوە',
      'statusCancelled': 'هەڵوەشێنراوە',
      'checkedInAtLabel': 'کاتی هاتنەژوورەوە',
      'doorScanner': 'سکانەری دەرگا',
      'scanQr': 'سکانکردنی QR',
      'toggleTorch': 'فلاش',
      'switchCamera': 'گۆڕینی کامێرا',
      'enterCodeManually': 'نووسینی کۆد بەدەست',
      'validateTicket': 'پشتڕاستکردنەوە',
      'cameraUnavailable': 'کامێرا بەردەست نییە',
      'useManualEntryHint': 'ڕێگە بدە بە کامێرا یان کۆدەکە بەدەست بنووسە.',
      'pointCameraAtQr': 'کامێرا ئاڕاستەی کۆدی QRی بلیتەکە بکە.',
      'scanError': 'هەڵەی سکانکردن',
      'scanCheckedInTitle': 'بە سەرکەوتوویی تۆمارکرا!',
      'scanDuplicateTitle': 'پێشتر تۆمارکراوە',
      'scanCancelledTitle': 'بلیت هەڵوەشێنراوەتەوە',
      'scanInvalidTitle': 'بلیت نادروستە',
      'liveCheckInProgress': 'ڕێژەی هاتنەژوورەوە',
      'pendingSyncChanges': 'گۆڕانکاری چاوەڕێی هاوکاتکردنن.',
      'syncNow': 'هاوکاتکردن',
      'biometricScannerReason': 'ناسنامەکەت پشتڕاست بکەرەوە بۆ کردنەوەی سکانەری QR.',
      'verifyingIdentity': 'پشتڕاستکردنەوەی ناسنامە...',
      'scannerLockedTitle': 'سکانەر قوفڵە',
      'scannerLockedSubtitle': 'پەنجەمۆر یان Face ID بەکاربهێنە بۆ کردنەوەی سکانەری دەرگا.',
      'unlockScanner': 'کردنەوەی سکانەر',
      'eventBanner': 'وێنەی چالاکی',
      'camera': 'کامێرا',
      'gallery': 'گەلەری',
      'takePhoto': 'وێنەگرتن',
      'chooseFromGallery': 'هەڵبژاردن لە گەلەری',
      'photoUploadedNotice': 'وێنەکە بە سەرکەوتوویی بەرزکرایەوە.',
      'openSettings': 'ڕێکخستنەکان',
      'shareEventLink': 'کۆپیکردنی بەستەری چالاکی',
      'linkCopiedNotice': 'بەستەری چالاکی کۆپی کرا.',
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
  String get categoryTech => _get('categoryTech');
  String get categorySports => _get('categorySports');
  String get categoryWorkshops => _get('categoryWorkshops');
  String get categorySeminars => _get('categorySeminars');
  String get allCategories => _get('allCategories');
  String get searchEventsHint => _get('searchEventsHint');
  String get clearSearch => _get('clearSearch');
  String get clearFilters => _get('clearFilters');
  String get filterAllDates => _get('filterAllDates');
  String get filterToday => _get('filterToday');
  String get filterThisWeek => _get('filterThisWeek');
  String get filterThisMonth => _get('filterThisMonth');
  String get availableOnly => _get('availableOnly');
  String get noEventsFound => _get('noEventsFound');
  String get noEventsHint => _get('noEventsHint');
  String get retry => _get('retry');
  String get soldOut => _get('soldOut');
  String get eventCancelled => _get('eventCancelled');
  String get eventDetails => _get('eventDetails');
  String get dateAndTime => _get('dateAndTime');
  String get venue => _get('venue');
  String get organizedBy => _get('organizedBy');
  String get seatAvailability => _get('seatAvailability');
  String get aboutEvent => _get('aboutEvent');
  String get bookTicket => _get('bookTicket');
  String get bookingComingPhase4 => _get('bookingComingPhase4');
  String get organizerDashboard => _get('organizerDashboard');
  String get createEvent => _get('createEvent');
  String get editEvent => _get('editEvent');
  String get cancelEvent => _get('cancelEvent');
  String get cancelEventConfirm => _get('cancelEventConfirm');
  String get deleteEvent => _get('deleteEvent');
  String get deleteEventConfirm => _get('deleteEventConfirm');
  String get confirm => _get('confirm');
  String get delete => _get('delete');
  String get clear => _get('clear');
  String get publishEvent => _get('publishEvent');
  String get saveChanges => _get('saveChanges');
  String get eventTitle => _get('eventTitle');
  String get category => _get('category');
  String get endTimeOptional => _get('endTimeOptional');
  String get capacity => _get('capacity');
  String get bannerUrlOptional => _get('bannerUrlOptional');
  String get description => _get('description');
  String get dangerZone => _get('dangerZone');
  String get fieldRequired => _get('fieldRequired');
  String get fieldTooShort => _get('fieldTooShort');
  String get titleTooShort => _get('titleTooShort');
  String get descriptionTooShort => _get('descriptionTooShort');
  String get capacityInvalid => _get('capacityInvalid');
  String get endTimeAfterStartError => _get('endTimeAfterStartError');
  String get eventCreatedNotice => _get('eventCreatedNotice');
  String get eventUpdatedNotice => _get('eventUpdatedNotice');
  String get eventCancelledNotice => _get('eventCancelledNotice');
  String get eventDeletedNotice => _get('eventDeletedNotice');
  String get actionFailed => _get('actionFailed');
  String get totalEvents => _get('totalEvents');
  String get activeEvents => _get('activeEvents');
  String get bookedSeats => _get('bookedSeats');
  String get myEvents => _get('myEvents');
  String get noOrganizerEvents => _get('noOrganizerEvents');
  String get upcomingTickets => _get('upcomingTickets');
  String get pastTickets => _get('pastTickets');
  String get noUpcomingTickets => _get('noUpcomingTickets');
  String get noPastTickets => _get('noPastTickets');
  String get browseEventsToBook => _get('browseEventsToBook');
  String get cancelBooking => _get('cancelBooking');
  String get cancelBookingConfirm => _get('cancelBookingConfirm');
  String get bookingCancelledNotice => _get('bookingCancelledNotice');
  String get ticketBookedNotice => _get('ticketBookedNotice');
  String get viewQrPass => _get('viewQrPass');
  String get ticketQrPass => _get('ticketQrPass');
  String get showQrAtDoor => _get('showQrAtDoor');
  String get statusBooked => _get('statusBooked');
  String get statusCheckedIn => _get('statusCheckedIn');
  String get statusCancelled => _get('statusCancelled');
  String get checkedInAtLabel => _get('checkedInAtLabel');
  String get doorScanner => _get('doorScanner');
  String get scanQr => _get('scanQr');
  String get toggleTorch => _get('toggleTorch');
  String get switchCamera => _get('switchCamera');
  String get enterCodeManually => _get('enterCodeManually');
  String get validateTicket => _get('validateTicket');
  String get cameraUnavailable => _get('cameraUnavailable');
  String get useManualEntryHint => _get('useManualEntryHint');
  String get pointCameraAtQr => _get('pointCameraAtQr');
  String get scanError => _get('scanError');
  String get scanCheckedInTitle => _get('scanCheckedInTitle');
  String get scanDuplicateTitle => _get('scanDuplicateTitle');
  String get scanCancelledTitle => _get('scanCancelledTitle');
  String get scanInvalidTitle => _get('scanInvalidTitle');
  String get liveCheckInProgress => _get('liveCheckInProgress');
  String get pendingSyncChanges => _get('pendingSyncChanges');
  String get syncNow => _get('syncNow');
  String get biometricScannerReason => _get('biometricScannerReason');
  String get verifyingIdentity => _get('verifyingIdentity');
  String get scannerLockedTitle => _get('scannerLockedTitle');
  String get scannerLockedSubtitle => _get('scannerLockedSubtitle');
  String get unlockScanner => _get('unlockScanner');
  String get eventBanner => _get('eventBanner');
  String get camera => _get('camera');
  String get gallery => _get('gallery');
  String get takePhoto => _get('takePhoto');
  String get chooseFromGallery => _get('chooseFromGallery');
  String get photoUploadedNotice => _get('photoUploadedNotice');
  String get openSettings => _get('openSettings');
  String get shareEventLink => _get('shareEventLink');
  String get linkCopiedNotice => _get('linkCopiedNotice');

  String checkedInProgressLabel(int checkedIn, int booked) {
    return switch (locale.languageCode) {
      'ar' => 'تم دخول $checkedIn من أصل $booked',
      'ku' => '$checkedIn لە $booked هاتوونەتە ژوورەوە',
      _ => '$checkedIn / $booked checked in',
    };
  }

  String seatsLeftCount(int count) {
    return switch (locale.languageCode) {
      'ar' => '$count مقعد متاح',
      'ku' => '$count کورسی ماوە',
      _ => count == 1 ? '1 seat left' : '$count seats left',
    };
  }

  String capacityBelowBooked(int minCapacity) {
    return switch (locale.languageCode) {
      'ar' => 'لا يمكن أن تقل السعة عن المقاعد المحجوزة ($minCapacity).',
      'ku' => 'توانای شوێن نابێت لە کورسی حجزکراو ($minCapacity) کەمتر بێت.',
      _ => 'Capacity cannot be less than booked seats ($minCapacity).',
    };
  }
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
