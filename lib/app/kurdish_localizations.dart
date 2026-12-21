import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Sorani Kurdish (`ku`) Material localizations so dates, times, pickers, and
/// Material UI labels render in Kurdish instead of falling back to Arabic.
class KurdishMaterialLocalizations extends DefaultMaterialLocalizations {
  const KurdishMaterialLocalizations();

  static const List<String> _months = [
    'کانوونی دووەم',
    'شوبات',
    'ئازار',
    'نیسان',
    'ئایار',
    'حوزەیران',
    'تەممووز',
    'ئاب',
    'ئەیلوول',
    'تشرینی یەکەم',
    'تشرینی دووەم',
    'کانوونی یەکەم',
  ];

  // Indexed by DateTime.weekday (1 = Monday .. 7 = Sunday).
  static const List<String> _weekdays = [
    'دووشەممە',
    'سێشەممە',
    'چوارشەممە',
    'پێنجشەممە',
    'هەینی',
    'شەممە',
    'یەکشەممە',
  ];

  // MaterialLocalizations expects Sunday (0) .. Saturday (6).
  static const List<String> _narrowWeekdays = [
    'ی',
    'د',
    'س',
    'چ',
    'پ',
    'هـ',
    'ش',
  ];

  @override
  List<String> get narrowWeekdays => _narrowWeekdays;

  @override
  int get firstDayOfWeekIndex => 6; // Saturday

  @override
  ScriptCategory get scriptCategory => ScriptCategory.tall;

  @override
  String get anteMeridiemAbbreviation => 'پ.ن';

  @override
  String get postMeridiemAbbreviation => 'د.ن';

  @override
  String formatMediumDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday، ${date.day} $month';
  }

  @override
  String formatFullDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday، ${date.day} $month ${date.year}';
  }

  @override
  String formatMonthYear(DateTime date) {
    final month = _months[date.month - 1];
    return '$month ${date.year}';
  }

  @override
  String formatShortMonthDay(DateTime date) {
    final month = _months[date.month - 1];
    return '${date.day} $month';
  }

  @override
  String formatShortDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  String formatCompactDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  DateTime? parseCompactDate(String? inputString) {
    if (inputString == null) return null;
    final parts = inputString.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  @override
  String formatHour(
    TimeOfDay timeOfDay, {
    bool alwaysUse24HourFormat = false,
  }) {
    if (alwaysUse24HourFormat) {
      return timeOfDay.hour.toString().padLeft(2, '0');
    }
    final hour = timeOfDay.hourOfPeriod == 0 ? 12 : timeOfDay.hourOfPeriod;
    return hour.toString();
  }

  @override
  String formatMinute(TimeOfDay timeOfDay) {
    return timeOfDay.minute.toString().padLeft(2, '0');
  }

  @override
  String formatTimeOfDay(
    TimeOfDay timeOfDay, {
    bool alwaysUse24HourFormat = false,
  }) {
    final minute = formatMinute(timeOfDay);
    if (alwaysUse24HourFormat) {
      return '${formatHour(timeOfDay, alwaysUse24HourFormat: true)}:$minute';
    }
    final hour = formatHour(timeOfDay, alwaysUse24HourFormat: false);
    final period = timeOfDay.period == DayPeriod.am
        ? anteMeridiemAbbreviation
        : postMeridiemAbbreviation;
    return '$hour:$minute $period';
  }

  @override
  TimeOfDayFormat timeOfDayFormat({bool alwaysUse24HourFormat = false}) {
    return alwaysUse24HourFormat
        ? TimeOfDayFormat.HH_colon_mm
        : TimeOfDayFormat.h_colon_mm_space_a;
  }

  @override
  String get dateSeparator => '/';

  @override
  String get dateHelpText => 'dd/mm/yyyy';

  @override
  String get okButtonLabel => 'باشە';

  @override
  String get cancelButtonLabel => 'پاشگەزبوونەوە';

  @override
  String get closeButtonLabel => 'داخستن';

  @override
  String get closeButtonTooltip => 'داخستن';

  @override
  String get backButtonTooltip => 'گەڕانەوە';

  @override
  String get continueButtonLabel => 'بەردەوام بە';

  @override
  String get copyButtonLabel => 'کۆپی';

  @override
  String get cutButtonLabel => 'بڕین';

  @override
  String get pasteButtonLabel => 'پەیست';

  @override
  String get selectAllButtonLabel => 'هەڵبژاردنی هەموو';

  @override
  String get deleteButtonTooltip => 'سڕینەوە';

  @override
  String get searchFieldLabel => 'گەڕان';

  @override
  String get datePickerHelpText => 'بەروار هەڵبژێرە';

  @override
  String get saveButtonLabel => 'پاشەکەوتکردن';

  @override
  String get dateInputLabel => 'بەروار بنووسە';

  @override
  String get invalidDateFormatLabel => 'فۆرماتی نادروست.';

  @override
  String get invalidDateRangeLabel => 'مەودای نادروست.';

  @override
  String get dateOutOfRangeLabel => 'لە دەرەوەی مەودایە.';

  @override
  String get calendarModeButtonLabel => 'گۆڕین بۆ ڕۆژژمێر';

  @override
  String get inputDateModeButtonLabel => 'گۆڕین بۆ نووسین';

  @override
  String get timePickerDialHelpText => 'کات هەڵبژێرە';

  @override
  String get timePickerInputHelpText => 'کات بنووسە';

  @override
  String get timePickerHourLabel => 'کاتژمێر';

  @override
  String get timePickerMinuteLabel => 'خولەک';

  @override
  String get invalidTimeLabel => 'کاتێکی دروست بنووسە';

  @override
  String get modalBarrierDismissLabel => 'لابردن';

  @override
  String get drawerLabel => 'مینیوی گەڕان';

  @override
  String get menuBarMenuLabel => 'مینیو';

  @override
  String get dialogLabel => 'دیالۆگ';

  @override
  String get alertDialogLabel => 'ئاگادارکردنەوە';

  @override
  String get nextMonthTooltip => 'مانگی داهاتوو';

  @override
  String get previousMonthTooltip => 'مانگی پێشوو';

  @override
  String get selectYearSemanticsLabel => 'ساڵ هەڵبژێرە';

  @override
  String get unspecifiedDate => 'بەروار';

  @override
  String get unspecifiedDateRange => 'مەودای بەروار';
}

/// RTL [WidgetsLocalizations] for Kurdish (`ku`).
class KurdishWidgetsLocalizations extends DefaultWidgetsLocalizations {
  const KurdishWidgetsLocalizations();

  @override
  TextDirection get textDirection => TextDirection.rtl;
}

/// Sorani Kurdish (`ku`) Cupertino localizations so Cupertino date/time
/// pickers and dialogs render in Kurdish instead of Arabic.
class KurdishCupertinoLocalizations extends DefaultCupertinoLocalizations {
  const KurdishCupertinoLocalizations();

  @override
  String get anteMeridiemAbbreviation => 'پ.ن';

  @override
  String get postMeridiemAbbreviation => 'د.ن';

  @override
  String get todayLabel => 'ئەمڕۆ';

  @override
  String get alertDialogLabel => 'ئاگادارکردنەوە';

  @override
  String get copyButtonLabel => 'کۆپی';

  @override
  String get cutButtonLabel => 'بڕین';

  @override
  String get pasteButtonLabel => 'پەیست';

  @override
  String get selectAllButtonLabel => 'هەڵبژاردنی هەموو';

  @override
  DatePickerDateOrder get datePickerDateOrder => DatePickerDateOrder.dmy;

  @override
  String datePickerMonth(int monthIndex) {
    return KurdishMaterialLocalizations._months[(monthIndex - 1).clamp(0, 11)];
  }

  @override
  String datePickerMediumDate(DateTime date) {
    return const KurdishMaterialLocalizations().formatMediumDate(date);
  }
}

/// Delegate providing [KurdishMaterialLocalizations] for `ku`.
class KurdishMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const KurdishMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<MaterialLocalizations> load(Locale locale) async =>
      const KurdishMaterialLocalizations();

  @override
  bool shouldReload(KurdishMaterialLocalizationsDelegate old) => false;
}

/// Delegate providing [KurdishWidgetsLocalizations] for `ku`.
class KurdishWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const KurdishWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<WidgetsLocalizations> load(Locale locale) async =>
      const KurdishWidgetsLocalizations();

  @override
  bool shouldReload(KurdishWidgetsLocalizationsDelegate old) => false;
}

/// Delegate providing [KurdishCupertinoLocalizations] for `ku`.
class KurdishCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const KurdishCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<CupertinoLocalizations> load(Locale locale) async =>
      const KurdishCupertinoLocalizations();

  @override
  bool shouldReload(KurdishCupertinoLocalizationsDelegate old) => false;
}
