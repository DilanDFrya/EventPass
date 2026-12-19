import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventpass/app/bootstrap.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

Future<PrefsService> _createPrefsService([
  Map<String, Object> initialValues = const {},
]) async {
  SharedPreferences.setMockInitialValues(initialValues);
  final prefs = await SharedPreferences.getInstance();
  return PrefsService(prefs);
}

void main() {
  group('PrefsService', () {
    test('returns defaults when empty', () async {
      final service = await _createPrefsService();

      expect(service.getThemeMode(), ThemeMode.system);
      expect(service.getLocale(), const Locale('en'));
    });

    test('persists theme mode and locale changes', () async {
      final service = await _createPrefsService();

      await service.setThemeMode(ThemeMode.dark);
      await service.setLocale(const Locale('ku'));

      expect(service.getThemeMode(), ThemeMode.dark);
      expect(service.getLocale(), const Locale('ku'));
    });

    test('falls back to English for unsupported locale codes', () async {
      final service = await _createPrefsService({'locale_code': 'fr'});

      expect(service.getLocale(), const Locale('en'));
    });
  });

  group('EventPassApp Phase 1 shell', () {
    testWidgets('launches with navigation tabs and toggles theme', (
      WidgetTester tester,
    ) async {
      final prefsService = await _createPrefsService({
        'theme_mode': 'light',
        'locale_code': 'en',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsServiceProvider.overrideWithValue(prefsService)],
          child: const EventPassApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Foundation Ready'), findsOneWidget);
      expect(find.text('Discover'), findsWidgets);
      expect(find.text('My Tickets'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      await tester.tap(find.byTooltip('Toggle theme'));
      await tester.pumpAndSettle();

      expect(prefsService.getThemeMode(), ThemeMode.dark);
    });

    testWidgets('switches language and applies RTL directionality', (
      WidgetTester tester,
    ) async {
      final prefsService = await _createPrefsService({
        'theme_mode': 'light',
        'locale_code': 'en',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsServiceProvider.overrideWithValue(prefsService)],
          child: const EventPassApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.text('Appearance'))),
        TextDirection.ltr,
      );

      await tester.tap(find.text('کوردی (RTL)'));
      await tester.pumpAndSettle();

      expect(prefsService.getLocale(), const Locale('ku'));
      expect(
        Directionality.of(tester.element(find.text('ڕووکار'))),
        TextDirection.rtl,
      );

      await tester.tap(find.text('العربية (RTL)'));
      await tester.pumpAndSettle();

      expect(prefsService.getLocale(), const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.text('المظهر'))),
        TextDirection.rtl,
      );
    });
  });
}
