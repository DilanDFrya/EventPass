import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';

/// Shared helper to localize [EventCategory] labels cleanly.
String localizedCategoryLabel(AppLocalizations l10n, EventCategory category) {
  return switch (category) {
    EventCategory.tech => l10n.categoryTech,
    EventCategory.sports => l10n.categorySports,
    EventCategory.workshops => l10n.categoryWorkshops,
    EventCategory.seminars => l10n.categorySeminars,
  };
}

/// Formats a local date and time using Flutter's active [MaterialLocalizations].
String formatEventDateTime(BuildContext context, DateTime dateTime) {
  final localizations = MaterialLocalizations.of(context);
  final local = dateTime.toLocal();
  final date = localizations.formatMediumDate(local);
  final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return '$date • $time';
}

const _shortMonths = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
];

/// Modern event discovery card with a rich gradient/photo cover, floating
/// calendar badge, translucent status pills, and crisp metadata rows.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.trailing,
  });

  final Event event;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final localStart = event.startTime.toLocal();

    final (seatLabel, seatBg, seatFg) = event.isCancelled
        ? (
            l10n.eventCancelled,
            colorScheme.error.withValues(alpha: 0.90),
            Colors.white,
          )
        : event.isSoldOut
            ? (
                l10n.soldOut,
                colorScheme.error.withValues(alpha: 0.90),
                Colors.white,
              )
            : (
                l10n.seatsLeftCount(event.remainingSeats),
                Colors.black.withValues(alpha: 0.44),
                Colors.white,
              );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 146,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _EventCoverHeader(event: event),
                    // Bottom scrim so overlaid pills always stay crisp.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x22000000),
                            Colors.transparent,
                            Color(0x66000000),
                          ],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: 12,
                      start: 12,
                      child: GlassPill(
                        label: localizedCategoryLabel(l10n, event.category),
                        icon: event.category.icon,
                      ),
                    ),
                    PositionedDirectional(
                      top: 12,
                      end: 12,
                      child: _DateBadge(date: localStart),
                    ),
                    PositionedDirectional(
                      bottom: 12,
                      start: 12,
                      child: GlassPill(
                        label: seatLabel,
                        icon: event.isCancelled
                            ? Icons.block_rounded
                            : Icons.event_seat_rounded,
                        backgroundColor: seatBg,
                        foregroundColor: seatFg,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              decoration: event.isCancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 6),
                          trailing!,
                        ],
                      ],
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
                            formatEventDateTime(context, event.startTime),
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
                    const SizedBox(height: 5),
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
                            event.venue,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final month = _shortMonths[(date.month - 1).clamp(0, 11)];
    return Container(
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            month,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppTheme.brandIndigo,
            ),
          ),
          Text(
            '${date.day}',
            style: const TextStyle(
              fontSize: 17,
              height: 1.05,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventCoverHeader extends StatelessWidget {
  const _EventCoverHeader({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final hasBanner = event.bannerUrl != null && event.bannerUrl!.isNotEmpty;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(gradient: event.category.gradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecorativeCoverPattern(),
          Center(
            child: Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30),
                ),
              ),
              child: Icon(
                event.category.icon,
                size: 34,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (!hasBanner) return fallback;
    return Image.network(
      event.bannerUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
