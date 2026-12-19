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
import 'package:eventpass/shared/ui/premium_widgets.dart';

enum _TicketFilter { upcoming, past }

/// Displays the authenticated user's upcoming and past tickets as modern
/// wallet-style passes with perforated dividers.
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

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.myTickets),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: IconButton.filledTonal(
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
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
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
                loading: () => const EventPassLoadingState(compact: true),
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
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.55,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.confirmation_number_outlined,
                              size: 44,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filter == _TicketFilter.upcoming
                              ? l10n.noUpcomingTickets
                              : l10n.noPastTickets,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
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
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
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
    final isDark = theme.brightness == Brightness.dark;

    final (statusLabel, statusBg, statusIcon) = switch (ticket.status) {
      CheckInStatus.booked => (
        l10n.statusBooked,
        Colors.black.withValues(alpha: 0.34),
        Icons.confirmation_number_rounded,
      ),
      CheckInStatus.checkedIn => (
        l10n.statusCheckedIn,
        const Color(0xFF059669).withValues(alpha: 0.92),
        Icons.verified_rounded,
      ),
      CheckInStatus.cancelled => (
        l10n.statusCancelled,
        colorScheme.error.withValues(alpha: 0.92),
        Icons.cancel_rounded,
      ),
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenQr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored boarding-pass top strip.
              Container(
                decoration: BoxDecoration(
                  gradient: ticket.isCancelled
                      ? LinearGradient(
                          colors: [
                            colorScheme.surfaceContainerHighest,
                            colorScheme.outlineVariant,
                          ],
                        )
                      : ticket.eventCategory.gradient,
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    GlassPill(
                      label: statusLabel,
                      icon: statusIcon,
                      backgroundColor: statusBg,
                    ),
                    const Spacer(),
                    Icon(
                      ticket.eventCategory.icon,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.eventTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        decoration: ticket.isCancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            formatEventDateTime(context, ticket.eventStartTime),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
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
                          size: 15,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            ticket.eventVenue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const TicketPerforationDivider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
                child: Row(
                  children: [
                    if (onCancel != null)
                      TextButton.icon(
                        onPressed: isMutating ? null : onCancel,
                        icon: const Icon(Icons.cancel_outlined, size: 17),
                        label: Text(l10n.cancelBooking),
                        style: TextButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          ticket.qrCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFamily: 'monospace',
                            color: colorScheme.onSurfaceVariant,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    if (onCancel != null) const Spacer(),
                    FilledButton.tonalIcon(
                      onPressed: onOpenQr,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.qr_code_rounded, size: 18),
                      label: Text(l10n.viewQrPass),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
