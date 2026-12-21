import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/ui/offline_banner.dart';

/// Persistent app shell with a modern floating glassmorphic capsule navigation
/// dock. Shows the Organizer tab only when [isOrganizer] is `true`, while
/// keeping branch indices stable across role changes.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.isOrganizer,
    this.isSuperAdmin = false,
  });

  static const int discoverBranchIndex = 0;
  static const int ticketsBranchIndex = 1;
  static const int organizerBranchIndex = 2;
  static const int adminBranchIndex = 3;
  static const int profileBranchIndex = 4;

  final StatefulNavigationShell navigationShell;
  final bool isOrganizer;
  final bool isSuperAdmin;

  List<int> get _visibleBranches => [
        discoverBranchIndex,
        ticketsBranchIndex,
        if (isOrganizer) organizerBranchIndex,
        if (isSuperAdmin) adminBranchIndex,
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

    final items = <_NavDockItem>[
      _NavDockItem(
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: l10n.discover,
      ),
      _NavDockItem(
        icon: Icons.confirmation_number_outlined,
        selectedIcon: Icons.confirmation_number_rounded,
        label: l10n.myTickets,
      ),
      if (isOrganizer)
        _NavDockItem(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
          label: l10n.organizer,
        ),
      if (isSuperAdmin)
        _NavDockItem(
          icon: Icons.manage_accounts_outlined,
          selectedIcon: Icons.manage_accounts_rounded,
          label: l10n.adminTab,
        ),
      _NavDockItem(
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: l10n.profile,
      ),
    ];

    return Scaffold(
      extendBody: true,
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
      bottomNavigationBar: _FloatingGlassNavDock(
        items: items,
        selectedIndex: selectedIndex >= 0 ? selectedIndex : 0,
        onSelected: _onDestinationSelected,
      ),
    );
  }
}

class _NavDockItem {
  const _NavDockItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _FloatingGlassNavDock extends StatelessWidget {
  const _FloatingGlassNavDock({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_NavDockItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glassFill = isDark
        ? const Color(0xFF131726).withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.84);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFF0F172A).withValues(alpha: 0.08);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.45)
                    : AppTheme.brandIndigo.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: isDark
                    ? AppTheme.brandIndigo.withValues(alpha: 0.16)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                height: 68,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: glassFill,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _NavDockButton(
                          item: items[i],
                          isSelected: i == selectedIndex,
                          onTap: () => onSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDockButton extends StatelessWidget {
  const _NavDockButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final _NavDockItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unselectedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: AppTheme.brandIndigo.withValues(alpha: 0.14),
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.brandGradient : null,
            borderRadius: BorderRadius.circular(22),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.brandIndigo.withValues(alpha: 0.34),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.max,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                scale: isSelected ? 1.08 : 1.0,
                child: Icon(
                  isSelected ? item.selectedIcon : item.icon,
                  size: 21,
                  color: isSelected ? Colors.white : unselectedColor,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : unselectedColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
