import 'package:eventpass/features/events/domain/category.dart';

enum EventStatus {
  active,
  cancelled;

  String get apiValue => name;

  static EventStatus fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'cancelled' => EventStatus.cancelled,
      _ => EventStatus.active,
    };
  }
}

/// Immutable domain entity representing a campus event.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.venue,
    required this.startTime,
    this.endTime,
    required this.capacity,
    required this.bookedCount,
    this.checkedInCount = 0,
    this.bannerUrl,
    required this.status,
    required this.organizerId,
    required this.organizerName,
    this.organizerDepartment,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final EventCategory category;
  final String venue;
  final DateTime startTime;
  final DateTime? endTime;
  final int capacity;
  final int bookedCount;
  final int checkedInCount;
  final String? bannerUrl;
  final EventStatus status;
  final String organizerId;
  final String organizerName;
  final String? organizerDepartment;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get remainingSeats {
    final remaining = capacity - bookedCount;
    return remaining < 0 ? 0 : remaining;
  }

  bool get isSoldOut => remainingSeats == 0;
  bool get isCancelled => status == EventStatus.cancelled;

  double get fillRatio {
    if (capacity <= 0) return 0;
    final ratio = bookedCount / capacity;
    return ratio.clamp(0.0, 1.0);
  }

  double get checkInRatio {
    if (bookedCount <= 0) return 0;
    final ratio = checkedInCount / bookedCount;
    return ratio.clamp(0.0, 1.0);
  }

  Event copyWith({
    String? id,
    String? title,
    String? description,
    EventCategory? category,
    String? venue,
    DateTime? startTime,
    DateTime? endTime,
    bool clearEndTime = false,
    int? capacity,
    int? bookedCount,
    int? checkedInCount,
    String? bannerUrl,
    bool clearBannerUrl = false,
    EventStatus? status,
    String? organizerId,
    String? organizerName,
    String? organizerDepartment,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      venue: venue ?? this.venue,
      startTime: startTime ?? this.startTime,
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      capacity: capacity ?? this.capacity,
      bookedCount: bookedCount ?? this.bookedCount,
      checkedInCount: checkedInCount ?? this.checkedInCount,
      bannerUrl: clearBannerUrl ? null : (bannerUrl ?? this.bannerUrl),
      status: status ?? this.status,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      organizerDepartment: organizerDepartment ?? this.organizerDepartment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Event &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            description == other.description &&
            category == other.category &&
            venue == other.venue &&
            startTime == other.startTime &&
            endTime == other.endTime &&
            capacity == other.capacity &&
            bookedCount == other.bookedCount &&
            checkedInCount == other.checkedInCount &&
            bannerUrl == other.bannerUrl &&
            status == other.status &&
            organizerId == other.organizerId &&
            organizerName == other.organizerName &&
            organizerDepartment == other.organizerDepartment;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    category,
    venue,
    startTime,
    endTime,
    capacity,
    bookedCount,
    checkedInCount,
    bannerUrl,
    status,
    organizerId,
    organizerName,
    organizerDepartment,
  );
}
