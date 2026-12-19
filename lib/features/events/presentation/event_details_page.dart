import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_exception.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/features/tickets/presentation/ticket_controllers.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';
import 'package:eventpass/shared/ui/primary_button.dart';

/// Displays full event information with a hero cover header, live capacity bar,
/// shareable deep link action, and role-appropriate bottom actions.
class EventDetailsPage extends ConsumerWidget {
  const EventDetailsPage({
    super.key,
    required this.eventId,
  });

  final String eventId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Event event,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteEvent),
        content: Text(l10n.deleteEventConfirm),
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
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final deleted = await ref
        .read(eventMutationControllerProvider.notifier)
        .deleteEvent(event.id);
    if (!context.mounted) return;
    if (deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.eventDeletedNotice)),
      );
      context.pop();
    } else {
      final err = ref.read(eventMutationControllerProvider).error;
      final msg = err is EventException ? err.message : l10n.actionFailed;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final eventAsync = ref.watch(eventDetailsProvider(eventId));
    final currentUser = ref.watch(authControllerProvider).user;
    final isMutating = ref.watch(eventMutationControllerProvider).isLoading;
    final isBooking = ref.watch(ticketMutationControllerProvider).isLoading;
    final myTickets =
        ref.watch(myTicketsProvider).asData?.value ?? const <Ticket>[];
    final activeTicket = myTickets
        .where((t) => t.eventId == eventId && !t.isCancelled)
        .firstOrNull;

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.eventDetails),
        actions: eventAsync.maybeWhen(
          data: (event) {
            final isOwner =
                currentUser != null && currentUser.id == event.organizerId;
            return [
              IconButton(
                tooltip: l10n.shareEventLink,
                onPressed: () async {
                  final link = 'https://eventpass.app/events/${event.id}';
                  await Clipboard.setData(ClipboardData(text: link));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.linkCopiedNotice)),
                  );
                },
                icon: const Icon(Icons.share_outlined),
              ),
              if (isOwner) ...[
                IconButton(
                  tooltip: l10n.editEvent,
                  onPressed: isMutating
                      ? null
                      : () => context.push('/organizer/events/${event.id}/edit'),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.deleteEvent,
                  onPressed: isMutating
                      ? null
                      : () => _confirmDelete(context, ref, event),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ];
          },
          orElse: () => null,
        ),
      ),
      body: eventAsync.when(
        loading: () => const EventPassLoadingState(),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  error is EventException ? error.message : error.toString(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      ref.invalidate(eventDetailsProvider(eventId)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (event) {
          final isOwner =
              currentUser != null && currentUser.id == event.organizerId;
          final hasBanner =
              event.bannerUrl != null && event.bannerUrl!.isNotEmpty;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        height: 184,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            hasBanner
                                ? Image.network(
                                    event.bannerUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _gradientBanner(event),
                                  )
                                : _gradientBanner(event),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0x88000000),
                                  ],
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              bottom: 14,
                              start: 14,
                              end: 14,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  GlassPill(
                                    label: localizedCategoryLabel(
                                      l10n,
                                      event.category,
                                    ),
                                    icon: event.category.icon,
                                  ),
                                  if (event.isCancelled)
                                    GlassPill(
                                      label: l10n.eventCancelled,
                                      icon: Icons.block_rounded,
                                      backgroundColor:
                                          colorScheme.error.withValues(
                                            alpha: 0.9,
                                          ),
                                    )
                                  else if (event.isSoldOut)
                                    GlassPill(
                                      label: l10n.soldOut,
                                      icon: Icons.event_busy_rounded,
                                      backgroundColor:
                                          colorScheme.error.withValues(
                                            alpha: 0.9,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      event.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _DetailRow(
                              icon: Icons.schedule_rounded,
                              label: l10n.dateAndTime,
                              value: event.endTime != null
                                  ? '${formatEventDateTime(context, event.startTime)}\n→ ${formatEventDateTime(context, event.endTime!)}'
                                  : formatEventDateTime(
                                      context,
                                      event.startTime,
                                    ),
                            ),
                            const Divider(height: 24),
                            _DetailRow(
                              icon: Icons.location_on_outlined,
                              label: l10n.venue,
                              value: event.venue,
                            ),
                            const Divider(height: 24),
                            _DetailRow(
                              icon: Icons.person_outline_rounded,
                              label: l10n.organizedBy,
                              value: event.organizerDepartment != null &&
                                      event.organizerDepartment!.isNotEmpty
                                  ? '${event.organizerName} • ${event.organizerDepartment}'
                                  : event.organizerName,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.seatAvailability,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${event.bookedCount} / ${event.capacity}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: event.fillRatio,
                                minHeight: 9,
                                backgroundColor:
                                    colorScheme.surfaceContainerHighest,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              event.isSoldOut
                                  ? l10n.soldOut
                                  : l10n.seatsLeftCount(event.remainingSeats),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.aboutEvent,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      event.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.55,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    border: Border(
                      top: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                  child: isOwner
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: isMutating
                                    ? null
                                    : () => context.push(
                                          '/organizer/scanner?eventId=${event.id}',
                                        ),
                                icon: const Icon(Icons.qr_code_scanner_rounded),
                                label: Text(l10n.scanQr),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: PrimaryButton(
                                label: l10n.editEvent,
                                icon: Icons.edit_outlined,
                                isLoading: isMutating,
                                onPressed: () => context.push(
                                  '/organizer/events/${event.id}/edit',
                                ),
                              ),
                            ),
                          ],
                        )
                      : activeTicket != null
                          ? PrimaryButton(
                              label: l10n.viewQrPass,
                              icon: Icons.qr_code_2_rounded,
                              onPressed: () =>
                                  context.push('/tickets/${activeTicket.id}'),
                            )
                          : PrimaryButton(
                              label: event.isCancelled
                                  ? l10n.eventCancelled
                                  : event.isSoldOut
                                      ? l10n.soldOut
                                      : l10n.bookTicket,
                              icon: Icons.confirmation_number_outlined,
                              isLoading: isBooking,
                              onPressed: event.isCancelled || event.isSoldOut
                                  ? null
                                  : () async {
                                      final ticket = await ref
                                          .read(
                                            ticketMutationControllerProvider
                                                .notifier,
                                          )
                                          .bookTicket(event.id);
                                      if (!context.mounted) return;
                                      if (ticket != null) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              l10n.ticketBookedNotice,
                                            ),
                                            action: SnackBarAction(
                                              label: l10n.viewQrPass,
                                              onPressed: () => context.push(
                                                '/tickets/${ticket.id}',
                                              ),
                                            ),
                                          ),
                                        );
                                      } else {
                                        final err = ref
                                            .read(
                                              ticketMutationControllerProvider,
                                            )
                                            .error;
                                        final msg = err is TicketException
                                            ? err.message
                                            : l10n.actionFailed;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text(msg)),
                                        );
                                      }
                                    },
                            ),
                ),
              ),
            ],
          );
        },
      ),
    ),
    );
  }

  Widget _gradientBanner(Event event) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: event.category.gradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecorativeCoverPattern(),
          Center(
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30),
                ),
              ),
              child: Icon(
                event.category.icon,
                size: 44,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
