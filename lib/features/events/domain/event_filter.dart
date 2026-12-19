import 'package:eventpass/features/events/domain/category.dart';

enum EventDatePreset {
  all,
  today,
  thisWeek,
  thisMonth,
}

/// Filter parameters for querying the event discovery feed.
class EventFilter {
  const EventFilter({
    this.query = '',
    this.category,
    this.datePreset = EventDatePreset.all,
    this.availableOnly = false,
    this.includeCancelled = false,
  });

  final String query;
  final EventCategory? category;
  final EventDatePreset datePreset;
  final bool availableOnly;
  final bool includeCancelled;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      category != null ||
      datePreset != EventDatePreset.all ||
      availableOnly ||
      includeCancelled;

  /// Computes UTC `[dateFrom, dateTo]` bounds for the active [datePreset].
  ({DateTime? from, DateTime? to}) computeDateRange({DateTime? now}) {
    final base = (now ?? DateTime.now()).toLocal();
    final startOfToday = DateTime(base.year, base.month, base.day);

    return switch (datePreset) {
      EventDatePreset.all => (from: null, to: null),
      EventDatePreset.today => (
        from: startOfToday.toUtc(),
        to: startOfToday
            .add(const Duration(days: 1))
            .subtract(const Duration(milliseconds: 1))
            .toUtc(),
      ),
      EventDatePreset.thisWeek => (
        from: startOfToday.toUtc(),
        to: startOfToday
            .add(const Duration(days: 7))
            .subtract(const Duration(milliseconds: 1))
            .toUtc(),
      ),
      EventDatePreset.thisMonth => (
        from: startOfToday.toUtc(),
        to: startOfToday
            .add(const Duration(days: 30))
            .subtract(const Duration(milliseconds: 1))
            .toUtc(),
      ),
    };
  }

  EventFilter copyWith({
    String? query,
    EventCategory? category,
    bool clearCategory = false,
    EventDatePreset? datePreset,
    bool? availableOnly,
    bool? includeCancelled,
  }) {
    return EventFilter(
      query: query ?? this.query,
      category: clearCategory ? null : (category ?? this.category),
      datePreset: datePreset ?? this.datePreset,
      availableOnly: availableOnly ?? this.availableOnly,
      includeCancelled: includeCancelled ?? this.includeCancelled,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is EventFilter &&
            runtimeType == other.runtimeType &&
            query == other.query &&
            category == other.category &&
            datePreset == other.datePreset &&
            availableOnly == other.availableOnly &&
            includeCancelled == other.includeCancelled;
  }

  @override
  int get hashCode => Object.hash(
    query,
    category,
    datePreset,
    availableOnly,
    includeCancelled,
  );
}
