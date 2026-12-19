import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';

/// Organizer command dashboard with gradient live check-in hero card,
/// KPI tiles, and event management cards.
class OrganizerDashboardPage extends ConsumerWidget {
  const OrganizerDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final myEventsAsync = ref.watch(organizerEventsProvider);

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.organizerDashboard),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: IconButton.filledTonal(
              tooltip: l10n.doorScanner,
              onPressed: () => context.push('/organizer/scanner'),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: IconButton.filledTonal(
              tooltip: l10n.createEvent,
              onPressed: () => context.push('/organizer/events/new'),
              icon: const Icon(Icons.add_rounded, size: 22),
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/organizer/events/new'),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.createEvent),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(organizerEventsProvider.notifier).refresh(),
        child: myEventsAsync.when(
          loading: () => const EventPassLoadingState(compact: true),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Center(
                child: FilledButton.icon(
                  onPressed: () =>
                      ref.read(organizerEventsProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ),
            ],
          ),
          data: (events) {
            final activeCount = events.where((e) => !e.isCancelled).length;
            final bookedTotal =
                events.fold<int>(0, (sum, e) => sum + e.bookedCount);
            final checkedInTotal =
                events.fold<int>(0, (sum, e) => sum + e.checkedInCount);
            final capacityTotal =
                events.fold<int>(0, (sum, e) => sum + e.capacity);
            final overallCheckInRatio = bookedTotal > 0
                ? (checkedInTotal / bookedTotal).clamp(0.0, 1.0)
                : 0.0;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 176),
              children: [
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroDarkGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.brandIndigo.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(child: DecorativeCoverPattern()),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.liveCheckInProgress,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
                                      ),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                GlassPill(
                                  label:
                                      '${(overallCheckInRatio * 100).round()}%',
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.18),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: overallCheckInRatio,
                                minHeight: 10,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.18),
                                valueColor: const AlwaysStoppedAnimation(
                                  Color(0xFF34D399),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${l10n.checkedInProgressLabel(checkedInTotal, bookedTotal)} • $bookedTotal / $capacityTotal',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: l10n.totalEvents,
                        value: '${events.length}',
                        icon: Icons.event_rounded,
                        color: AppTheme.brandIndigo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: l10n.activeEvents,
                        value: '$activeCount',
                        icon: Icons.check_circle_outline_rounded,
                        color: AppTheme.brandEmerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: l10n.bookedSeats,
                        value: '$bookedTotal',
                        icon: Icons.people_outline_rounded,
                        color: AppTheme.brandAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  l10n.myEvents,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (events.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 48,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.noOrganizerEvents,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final event in events) ...[
                    EventCard(
                      key: ValueKey('org-${event.id}'),
                      event: event,
                      onTap: () => context.push('/events/${event.id}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            tooltip: l10n.scanQr,
                            onPressed: () => context.push(
                              '/organizer/scanner?eventId=${event.id}',
                            ),
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: l10n.editEvent,
                            onPressed: () => context.push(
                              '/organizer/events/${event.id}/edit',
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n.checkedInProgressLabel(
                                  event.checkedInCount,
                                  event.bookedCount,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                '${event.bookedCount} / ${event.capacity}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: event.checkInRatio,
                              minHeight: 6,
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
              ],
            );
          },
        ),
      ),
    ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
