import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/features/tickets/presentation/ticket_controllers.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

enum _TicketFilter { upcoming, past }

/// Displays the authenticated user's upcoming and past booked tickets.
class MyTicketsPage extends ConsumerStatefulWidget {
  const MyTicketsPage({super.key});

  @override
  ConsumerState<MyTicketsPage> createState() => _MyTicketsPageState();
}

class _MyTicketsPageState extends ConsumerState<MyTicketsPage> {
  _TicketFilter _filter = _TicketFilter.upcoming;

  Future<void> _confirmCancel(Ticket ticket) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelBooking),
        content: Text(l10n.cancelBookingConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await ref
        .read(ticketMutationControllerProvider.notifier)
        .cancelTicket(ticket);
    if (!mounted) return;

    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.bookingCancelledNotice)),
      );
    } else {
      final err = ref.read(ticketMutationControllerProvider).error;
      final msg = err is TicketException ? err.message : l10n.actionFailed;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ticketsAsync = ref.watch(myTicketsProvider);
    final isMutating = ref.watch(ticketMutationControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myTickets),
        actions: [
          IconButton(
            tooltip: l10n.toggleTheme,
            onPressed: () {
              ref
                  .read(themeModeProvider.notifier)
                  .toggleLightDark(currentBrightness: theme.brightness);
            },
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_TicketFilter>(
                segments: [
                  ButtonSegment<_TicketFilter>(
                    value: _TicketFilter.upcoming,
                    label: Text(l10n.upcomingTickets),
                    icon: const Icon(Icons.upcoming_outlined),
                  ),
                  ButtonSegment<_TicketFilter>(
                    value: _TicketFilter.past,
                    label: Text(l10n.pastTickets),
                    icon: const Icon(Icons.history_rounded),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (selection) {
                  setState(() => _filter = selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(myTicketsProvider.notifier).refresh(),
              child: ticketsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      err is TicketException ? err.message : err.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: FilledButton.icon(
                        onPressed: () =>
                            ref.read(myTicketsProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.retry),
                      ),
                    ),
                  ],
                ),
                data: (allTickets) {
                  final filtered = allTickets
                      .where(
                        (t) => _filter == _TicketFilter.upcoming
                            ? t.isUpcoming
                            : t.isPast,
                      )
                      .toList();

                  if (filtered.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: [
                        const SizedBox(height: 48),
                        Icon(
                          Icons.confirmation_number_outlined,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _filter == _TicketFilter.upcoming
                              ? l10n.noUpcomingTickets
                              : l10n.noPastTickets,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.browseEventsToBook,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final ticket = filtered[index];
                      return _TicketCard(
                        key: ValueKey(ticket.id),
                        ticket: ticket,
                        isMutating: isMutating,
                        onOpenQr: () => context.push('/tickets/${ticket.id}'),
                        onCancel: ticket.isBooked
                            ? () => _confirmCancel(ticket)
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    super.key,
    required this.ticket,
    required this.isMutating,
    required this.onOpenQr,
    this.onCancel,
  });

  final Ticket ticket;
  final bool isMutating;
  final VoidCallback onOpenQr;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = ticket.eventCategory.accentColor(colorScheme);

    final (statusLabel, statusBg, statusFg) = switch (ticket.status) {
      CheckInStatus.booked => (
        l10n.statusBooked,
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
      ),
      CheckInStatus.checkedIn => (
        l10n.statusCheckedIn,
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
      ),
      CheckInStatus.cancelled => (
        l10n.statusCancelled,
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
      ),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenQr,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      ticket.isCancelled
                          ? Icons.cancel_outlined
                          : Icons.qr_code_2_rounded,
                      color: accent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ticket.eventTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      formatEventDateTime(context, ticket.eventStartTime),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ticket.eventVenue,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  if (onCancel != null)
                    TextButton.icon(
                      onPressed: isMutating ? null : onCancel,
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(l10n.cancelBooking),
                      style: TextButton.styleFrom(
                        foregroundColor: colorScheme.error,
                      ),
                    ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: onOpenQr,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    icon: const Icon(Icons.qr_code_rounded, size: 18),
                    label: Text(l10n.viewQrPass),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
