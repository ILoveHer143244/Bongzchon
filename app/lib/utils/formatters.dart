import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Formatting helpers for money, dates and durations.
class Fmt {
  Fmt._();

  static final _whole = NumberFormat('#,##0', 'en_US');
  static final _cents = NumberFormat('#,##0.00', 'en_US');
  static final _plain = NumberFormat('#,##0.##', 'en_US');

  /// ₱1,500 or ₱1,500.50
  static String money(num value) {
    final v = value.toDouble();
    final hasCents = (v - v.roundToDouble()).abs() >= 0.005;
    return '₱${hasCents ? _cents.format(v) : _whole.format(v)}';
  }

  /// 12 or 12.5 (no trailing zeros).
  static String number(num value) => _plain.format(value);

  /// Value for a text field: "1500", "1500.5", or "" for 0.
  static String input(num? value) {
    if (value == null || value == 0) return '';
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  static String kg(num value) => '${number(value)} kg';

  static String date(DateTime d) => DateFormat('EEE, MMM d, y').format(d);
  static String shortDate(DateTime d) => DateFormat('MMM d').format(d);
  static String time(DateTime d) => DateFormat('h:mm a').format(d);
  static String dateTime(DateTime d) => '${date(d)} · ${time(d)}';
  static String timeOfDay(TimeOfDay t) =>
      time(DateTime(2000, 1, 1, t.hour, t.minute));

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "Today", "Tomorrow", "Yesterday", or "Wed, Dec 9, 2026".
  static String dayLabel(DateTime d) {
    final today = dateOnly(DateTime.now());
    final diff = dateOnly(d).difference(today).inDays;
    return switch (diff) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => date(d),
    };
  }

  /// 03:25:09
  static String countdown(Duration d) {
    final s = d.inSeconds.abs();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(s ~/ 3600)}:${two(s % 3600 ~/ 60)}:${two(s % 60)}';
  }

  /// "3h 30m", "45m", "2h"
  static String durationShort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  /// "in 2h 5m" / "5m ago"
  static String relative(DateTime when, [DateTime? now]) {
    final diff = when.difference(now ?? DateTime.now());
    final mins = diff.inMinutes.abs();
    if (mins < 1) return 'now';
    final text = mins >= 60 * 24
        ? '${(mins / (60 * 24)).floor()}d'
        : durationShort(mins);
    return diff.isNegative ? '$text ago' : 'in $text';
  }

  /// Label for an order reminder setting.
  static String reminderLabel(int minutes) => switch (minutes) {
        0 => 'Off',
        1440 => 'in 1 day',
        _ when minutes % 60 == 0 =>
          'in ${minutes ~/ 60} hour${minutes == 60 ? '' : 's'}',
        _ => 'in $minutes minutes',
      };
}
