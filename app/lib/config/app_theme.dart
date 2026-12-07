import 'package:flutter/material.dart';

import '../models/enums.dart';

class AppTheme {
  AppTheme._();

  /// Roasted lechon skin.
  static const brand = Color(0xFFC2571A);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(seedColor: brand, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      cardTheme: const CardThemeData(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }

  /// Text/background colors for status pills, readable in light and dark.
  static (Color fg, Color bg) statusColors(
      MaterialColor base, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return (
      dark ? base.shade200 : base.shade800,
      base.withValues(alpha: dark ? 0.22 : 0.14),
    );
  }

  static MaterialColor orderStatusColor(OrderStatus s) => switch (s) {
        OrderStatus.pending => Colors.blueGrey,
        OrderStatus.cooking => Colors.deepOrange,
        OrderStatus.ready => Colors.green,
        OrderStatus.done => Colors.teal,
        OrderStatus.cancelled => Colors.red,
      };

  static MaterialColor timerStatusColor(TimerStatus s) => switch (s) {
        TimerStatus.scheduled => Colors.blueGrey,
        TimerStatus.running => Colors.deepOrange,
        TimerStatus.paused => Colors.amber,
        TimerStatus.finished => Colors.green,
      };
}
