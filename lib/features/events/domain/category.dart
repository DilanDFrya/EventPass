import 'package:flutter/material.dart';

/// Event categories specified for EventPass discovery and filtering.
enum EventCategory {
  tech,
  sports,
  workshops,
  seminars;

  String get apiValue => name;

  static EventCategory fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'tech' => EventCategory.tech,
      'sports' => EventCategory.sports,
      'workshops' => EventCategory.workshops,
      'seminars' => EventCategory.seminars,
      _ => EventCategory.tech,
    };
  }

  IconData get icon {
    return switch (this) {
      EventCategory.tech => Icons.memory_rounded,
      EventCategory.sports => Icons.sports_soccer_rounded,
      EventCategory.workshops => Icons.construction_rounded,
      EventCategory.seminars => Icons.menu_book_rounded,
    };
  }

  Color accentColor(ColorScheme colorScheme) {
    return switch (this) {
      EventCategory.tech => const Color(0xFF4F46E5),
      EventCategory.sports => const Color(0xFF059669),
      EventCategory.workshops => const Color(0xFFD97706),
      EventCategory.seminars => const Color(0xFF0284C7),
    };
  }
}
