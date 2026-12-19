import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';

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

/// Reusable Material 3 card displaying an event summary in feeds and dashboards.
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
    final accent = event.category.accentColor(colorScheme);

    final (seatLabel, seatBg, seatFg) = event.isCancelled
        ? (
            l10n.eventCancelled,
            colorScheme.errorContainer,
            colorScheme.onErrorContainer,
          )
        : event.isSoldOut
            ? (
                l10n.soldOut,
                colorScheme.errorContainer,
                colorScheme.onErrorContainer,
              )
            : (
                l10n.seatsLeftCount(event.remainingSeats),
                colorScheme.secondaryContainer,
                colorScheme.onSecondaryContainer,
              );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _EventCoverHeader(event: event, accent: accent),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _BadgeChip(
                        label: localizedCategoryLabel(l10n, event.category),
                        backgroundColor: accent.withValues(alpha: 0.14),
                        foregroundColor: accent,
                      ),
                      const SizedBox(width: 8),
                      _BadgeChip(
                        label: seatLabel,
                        backgroundColor: seatBg,
                        foregroundColor: seatFg,
                      ),
                      const Spacer(),
                      ?trailing,
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: event.isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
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
                          formatEventDateTime(context, event.startTime),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _EventCoverHeader extends StatelessWidget {
  const _EventCoverHeader({
    required this.event,
    required this.accent,
  });

  final Event event;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final hasBanner = event.bannerUrl != null && event.bannerUrl!.isNotEmpty;
    final fallback = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent,
            accent.withValues(alpha: 0.65),
          ],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Center(
        child: Icon(
          event.category.icon,
          size: 42,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    );

    return SizedBox(
      height: 112,
      child: hasBanner
          ? Image.network(
              event.bannerUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
