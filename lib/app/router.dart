import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/admin/presentation/admin_users_page.dart';
import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/auth/presentation/login_page.dart';
import 'package:eventpass/features/auth/presentation/profile_page.dart';
import 'package:eventpass/features/auth/presentation/register_page.dart';
import 'package:eventpass/features/events/presentation/create_event_page.dart';
import 'package:eventpass/features/events/presentation/event_details_page.dart';
import 'package:eventpass/features/events/presentation/event_feed_page.dart';
import 'package:eventpass/features/events/presentation/organizer_dashboard_page.dart';
import 'package:eventpass/features/tickets/presentation/my_tickets_page.dart';
import 'package:eventpass/features/tickets/presentation/organizer_scanner_page.dart';
import 'package:eventpass/features/tickets/presentation/ticket_qr_page.dart';
import 'package:eventpass/shared/ui/app_shell.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';

/// Route path constants shared across the app.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String discover = '/discover';
  static const String eventDetails = '/events/:id';
  static const String tickets = '/tickets';
  static const String ticketQr = '/tickets/:id';
  static const String organizer = '/organizer';
  static const String organizerCreateEvent = '/organizer/events/new';
  static const String organizerEditEvent = '/organizer/events/:id/edit';
  static const String organizerScanner = '/organizer/scanner';
  static const String admin = '/admin';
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
/// Deep link platform intent filters for `/events/:id` are finalized in Phase 6.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final fullUri = state.uri;

      final isOnSplash = location == AppRoutes.splash;
      final isOnAuthPage =
          location == AppRoutes.login || location == AppRoutes.register;
      final isOrganizerRoute = location == AppRoutes.organizer ||
          location.startsWith('${AppRoutes.organizer}/');
      final isAdminRoute = location == AppRoutes.admin;

      // Normalize deep links targeting `/events/:id` and preserve them across
      // login so opening a shared link lands on that exact event screen.
      final nextTarget = state.uri.queryParameters['next'];
      final isEventDeepLink = location.startsWith('/events/');

      if (authState.isInitializing) {
        if (isOnSplash) return null;
        if (isEventDeepLink) {
          return Uri(
            path: AppRoutes.splash,
            queryParameters: {'next': fullUri.toString()},
          ).toString();
        }
        return AppRoutes.splash;
      }

      if (!authState.isAuthenticated) {
        if (isOnAuthPage) return null;
        final desiredNext = isEventDeepLink ? fullUri.toString() : nextTarget;
        if (desiredNext != null && desiredNext.startsWith('/')) {
          return Uri(
            path: AppRoutes.login,
            queryParameters: {'next': desiredNext},
          ).toString();
        }
        return AppRoutes.login;
      }

      if (isOnSplash || isOnAuthPage) {
        if (nextTarget != null && nextTarget.startsWith('/')) {
          return nextTarget;
        }
        return AppRoutes.discover;
      }

      if (isOrganizerRoute && !authState.isOrganizer) {
        return AppRoutes.discover;
      }

      if (isAdminRoute && !authState.isSuperAdmin) {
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
      GoRoute(
        path: AppRoutes.eventDetails,
        name: 'event-details',
        builder: (context, state) => EventDetailsPage(
          eventId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.ticketQr,
        name: 'ticket-qr',
        builder: (context, state) => TicketQrPage(
          ticketId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.organizerCreateEvent,
        name: 'organizer-create-event',
        builder: (context, state) => const CreateEventPage(),
      ),
      GoRoute(
        path: AppRoutes.organizerEditEvent,
        name: 'organizer-edit-event',
        builder: (context, state) => CreateEventPage(
          eventId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.organizerScanner,
        name: 'organizer-scanner',
        builder: (context, state) => OrganizerScannerPage(
          eventId: state.uri.queryParameters['eventId'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Consumer(
            builder: (context, ref, _) {
              final isOrganizer = ref.watch(
                authControllerProvider.select((s) => s.isOrganizer),
              );
              final isSuperAdmin = ref.watch(
                authControllerProvider.select((s) => s.isSuperAdmin),
              );
              return AppShell(
                navigationShell: navigationShell,
                isOrganizer: isOrganizer,
                isSuperAdmin: isSuperAdmin,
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
                builder: (context, state) => const EventFeedPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tickets,
                name: 'tickets',
                builder: (context, state) => const MyTicketsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.organizer,
                name: 'organizer',
                builder: (context, state) => const OrganizerDashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.admin,
                name: 'admin',
                builder: (context, state) => const AdminUsersPage(),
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

class _SessionSplashPage extends StatelessWidget {
  const _SessionSplashPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: AmbientGlowBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogoMark(size: 76),
              const SizedBox(height: 18),
              Text(
                l10n.appName,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              const EventPassShimmerLoader(),
              const SizedBox(height: 14),
              Text(
                l10n.checkingSession,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
