import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/auth/presentation/login_page.dart';
import 'package:eventpass/features/auth/presentation/profile_page.dart';
import 'package:eventpass/features/auth/presentation/register_page.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';
import 'package:eventpass/shared/ui/app_shell.dart';

/// Route path constants shared across the app.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String discover = '/discover';
  static const String tickets = '/tickets';
  static const String organizer = '/organizer';
  static const String profile = '/profile';
}

/// Bridges Riverpod [AuthState] changes into a [Listenable] for `GoRouter`.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }
}

/// Centralized GoRouter configuration with auth/role redirects and a
/// state-preserving bottom-nav shell.
/// Deep links (`/events/:id`) are expanded in Phase 6.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      final isOnSplash = location == AppRoutes.splash;
      final isOnAuthPage =
          location == AppRoutes.login || location == AppRoutes.register;
      final isOrganizerRoute = location == AppRoutes.organizer ||
          location.startsWith('${AppRoutes.organizer}/');

      if (authState.isInitializing) {
        return isOnSplash ? null : AppRoutes.splash;
      }

      if (!authState.isAuthenticated) {
        return isOnAuthPage ? null : AppRoutes.login;
      }

      if (isOnSplash || isOnAuthPage) {
        return AppRoutes.discover;
      }

      if (isOrganizerRoute && !authState.isOrganizer) {
        return AppRoutes.discover;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const _SessionSplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Consumer(
            builder: (context, ref, _) {
              final isOrganizer = ref.watch(
                authControllerProvider.select((s) => s.isOrganizer),
              );
              return AppShell(
                navigationShell: navigationShell,
                isOrganizer: isOrganizer,
              );
            },
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.discover,
                name: 'discover',
                builder: (context, state) => const _TabPlaceholderPage(
                  tab: _PlaceholderTab.discover,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tickets,
                name: 'tickets',
                builder: (context, state) => const _TabPlaceholderPage(
                  tab: _PlaceholderTab.tickets,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.organizer,
                name: 'organizer',
                builder: (context, state) => const _TabPlaceholderPage(
                  tab: _PlaceholderTab.organizer,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

enum _PlaceholderTab { discover, tickets, organizer }

class _SessionSplashPage extends StatelessWidget {
  const _SessionSplashPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.confirmation_number_rounded,
              size: 56,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.appName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              l10n.checkingSession,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPlaceholderPage extends ConsumerWidget {
  const _TabPlaceholderPage({required this.tab});

  final _PlaceholderTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;

    final (title, subtitle, badge, icon) = switch (tab) {
      _PlaceholderTab.discover => (
        l10n.discover,
        l10n.discoverSubtitle,
        l10n.phaseBadge,
        Icons.explore_rounded,
      ),
      _PlaceholderTab.tickets => (
        l10n.myTickets,
        l10n.ticketsSubtitle,
        l10n.phaseBadge,
        Icons.confirmation_number_rounded,
      ),
      _PlaceholderTab.organizer => (
        l10n.organizer,
        l10n.organizerSubtitle,
        l10n.phase2Badge,
        Icons.dashboard_rounded,
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: l10n.toggleTheme,
            onPressed: () {
              ref
                  .read(themeModeProvider.notifier)
                  .toggleLightDark(currentBrightness: brightness);
            },
            icon: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Icon(icon, size: 40, color: colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    tab == _PlaceholderTab.discover
                        ? l10n.foundationReady
                        : title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tab == _PlaceholderTab.discover
                        ? l10n.foundationDescription
                        : subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (tab == _PlaceholderTab.discover) ...[
                    const SizedBox(height: 12),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
