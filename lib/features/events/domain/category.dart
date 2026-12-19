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
      EventCategory.workshops => const Color(0xFFEA580C),
      EventCategory.seminars => const Color(0xFF0284C7),
    };
  }

  /// Rich dual-tone gradient used on event cover headers and badges.
  LinearGradient get gradient {
    return switch (this) {
      EventCategory.tech => const LinearGradient(
        colors: [Color(0xFF4338CA), Color(0xFF7C3AED), Color(0xFF06B6D4)],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      EventCategory.sports => const LinearGradient(
        colors: [Color(0xFF047857), Color(0xFF10B981), Color(0xFF14B8A6)],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      EventCategory.workshops => const LinearGradient(
        colors: [Color(0xFFB45309), Color(0xFFEA580C), Color(0xFFF43F5E)],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
      EventCategory.seminars => const LinearGradient(
        colors: [Color(0xFF0369A1), Color(0xFF2563EB), Color(0xFF6366F1)],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      ),
    };
  }
}
