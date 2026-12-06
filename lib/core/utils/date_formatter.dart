import 'package:flutter/material.dart';

/// Shared date parsing and formatting helpers used across dashboards and lists.
class DateFormatter {
  DateFormatter._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _shortDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _fullDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Safely converts timestamps stored as int, double, or ISO/numeric String.
  static DateTime? parse(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is double) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final asInt = int.tryParse(trimmed);
      if (asInt != null) return DateTime.fromMillisecondsSinceEpoch(asInt);
      final iso = DateTime.tryParse(trimmed);
      if (iso != null) return iso;
      final parts = trimmed.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          return DateTime(y, m, d);
        }
      }
    }
    return null;
  }

  /// "14 May"
  static String shortDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]}';
  }

  /// "14 May 2026"
  static String fullDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  /// "Thu, 14 May"
  static String dayShort(DateTime date) {
    return '${_shortDays[date.weekday - 1]}, ${shortDate(date)}';
  }

  /// "Thu, 14 May 2026"
  static String dayFull(DateTime date) {
    return '${_shortDays[date.weekday - 1]}, ${fullDate(date)}';
  }

  /// "Today", "Tomorrow", or "Thursday, 14 May"
  static String relativeDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return '${_fullDays[date.weekday - 1]}, ${shortDate(date)}';
  }

  /// "14 May 2026, 2:30 PM"
  static String dateWithTime(BuildContext context, DateTime date) {
    final time = TimeOfDay.fromDateTime(date).format(context);
    return '${fullDate(date)}, $time';
  }

  /// "14 May, 2:30 PM"
  static String shortDateWithTime(BuildContext context, DateTime date) {
    final time = TimeOfDay.fromDateTime(date).format(context);
    return '${shortDate(date)}, $time';
  }

  /// "2026-05-14"
  static String dateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  /// Greeting based on current hour of day.
  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Formats marks without trailing ".0" when whole numbers.
  static String formatNumber(num value) {
    if (value == value.roundToDouble()) return '${value.round()}';
    return value.toStringAsFixed(1);
  }
}

