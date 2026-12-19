import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventpass/app/router.dart';
import 'package:eventpass/app/theme.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

/// Initializes core services and mounts the app inside a [ProviderScope].
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPreferences = await SharedPreferences.getInstance();
  final prefsService = PrefsService(sharedPreferences);

  // Phase 2 services (`SecureVault`, `DioClient`, `ApiAuthRepository`, and
  // `AuthController`) initialize lazily via Riverpod providers and restore any
  // persisted session automatically on launch.
  // Future phase initializations:
  // - Phase 5: LocalDb (SQLite), OutboxService, and Workmanager

  runApp(
    ProviderScope(
      overrides: [
        prefsServiceProvider.overrideWithValue(prefsService),
      ],
      child: const EventPassApp(),
    ),
  );
}

/// Root widget configuring theming, localization (LTR/RTL), and GoRouter.
class EventPassApp extends ConsumerWidget {
  const EventPassApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'EventPass',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizationConfig.supportedLocales,
      localizationsDelegates: AppLocalizationConfig.delegates,
      routerConfig: router,
    );
  }
}
