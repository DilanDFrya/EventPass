import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/features/tickets/presentation/ticket_controllers.dart';

/// Displays a unique, high-contrast scannable QR code pass for a booked ticket.
class TicketQrPage extends ConsumerWidget {
  const TicketQrPage({
    super.key,
    required this.ticketId,
  });

  final String ticketId;

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    Ticket ticket,
  ) async {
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
    if (confirmed != true || !context.mounted) return;

    final result = await ref
        .read(ticketMutationControllerProvider.notifier)
        .cancelTicket(ticket);
    if (!context.mounted) return;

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
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ticketAsync = ref.watch(ticketDetailsProvider(ticketId));
    final isMutating = ref.watch(ticketMutationControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ticketQrPass)),
      body: ticketAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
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
                  err is TicketException ? err.message : err.toString(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      ref.invalidate(ticketDetailsProvider(ticketId)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (ticket) {
          final (statusLabel, statusColor, statusIcon) = switch (ticket.status) {
            CheckInStatus.booked => (
              l10n.statusBooked,
              colorScheme.primary,
              Icons.confirmation_number_rounded,
            ),
            CheckInStatus.checkedIn => (
              l10n.statusCheckedIn,
              const Color(0xFF059669),
              Icons.verified_rounded,
            ),
            CheckInStatus.cancelled => (
              l10n.statusCancelled,
              colorScheme.error,
              Icons.cancel_rounded,
            ),
          };

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(statusIcon, size: 20, color: statusColor),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ticket.eventTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatEventDateTime(context, ticket.eventStartTime),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ticket.eventVenue,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Always render on pure white so door scanners read cleanly
                      // even when the attendee uses Dark Mode.
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Opacity(
                          opacity: ticket.isCancelled ? 0.35 : 1.0,
                          child: QrImageView(
                            data: ticket.qrCode,
                            version: QrVersions.auto,
                            size: 220,
                            backgroundColor: Colors.white,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SelectableText(
                        ticket.qrCode,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFamily: 'monospace',
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.showQrAtDoor,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Divider(height: 28),
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ticket.attendeeName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (ticket.checkedInAt != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              size: 18,
                              color: Color(0xFF059669),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${l10n.checkedInAtLabel}: ${formatEventDateTime(context, ticket.checkedInAt!)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFF059669),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (ticket.isBooked) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: isMutating
                      ? null
                      : () => _confirmCancel(context, ref, ticket),
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(l10n.cancelBooking),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
