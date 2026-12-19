import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/ui/offline_banner.dart';

/// Persistent bottom navigation shell used by [StatefulShellRoute.indexedStack].
/// Maps visible destinations dynamically so the Organizer tab is shown only
/// when [isOrganizer] is `true`, while keeping branch indices stable.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.isOrganizer,
  });

  static const int discoverBranchIndex = 0;
  static const int ticketsBranchIndex = 1;
  static const int organizerBranchIndex = 2;
  static const int profileBranchIndex = 3;

  final StatefulNavigationShell navigationShell;
  final bool isOrganizer;

  List<int> get _visibleBranches => isOrganizer
      ? const [
          discoverBranchIndex,
          ticketsBranchIndex,
          organizerBranchIndex,
          profileBranchIndex,
        ]
      : const [
          discoverBranchIndex,
          ticketsBranchIndex,
          profileBranchIndex,
        ];

  void _onDestinationSelected(int visibleIndex) {
    final branchIndex = _visibleBranches[visibleIndex];
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final syncStatus = ref.watch(syncStatusProvider);
    final visibleBranches = _visibleBranches;
    final selectedIndex = visibleBranches.indexOf(navigationShell.currentIndex);

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: OfflineBanner(
              isOffline: syncStatus.isOffline,
              pendingCount: syncStatus.pendingCount,
              isSyncing: syncStatus.isSyncing,
              onSyncTap: () => ref.read(syncStatusProvider.notifier).syncNow(),
            ),
          ),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex >= 0 ? selectedIndex : 0,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore_rounded),
              label: l10n.discover,
            ),
            NavigationDestination(
              icon: const Icon(Icons.confirmation_number_outlined),
              selectedIcon: const Icon(Icons.confirmation_number_rounded),
              label: l10n.myTickets,
            ),
            if (isOrganizer)
              NavigationDestination(
                icon: const Icon(Icons.dashboard_outlined),
                selectedIcon: const Icon(Icons.dashboard_rounded),
                label: l10n.organizer,
              ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: l10n.profile,
            ),
          ],
        ),
      ),
    );
  }
}
