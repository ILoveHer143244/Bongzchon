import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../models/enums.dart';

class AppTheme {
  AppTheme._();

  /// Roasted lechon skin.
  static const brand = Color(0xFFC2571A);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// Bundled in assets/fonts (SIL Open Font License, see OFL.txt there).
  static const fontFamily = 'GoogleSans';

  /// Light mode background: a warm off-white.
  static const pearl = Color(0xFFF7F5F0);

  /// Cards and fields in dark mode, a step up from the black background.
  static const cardDark = Color(0xFF161616);

  /// The colored band behind each screen's title in dark mode.
  static const bandDark = Color(0xFF6B2A0A);

  /// Color of the header band behind each screen's title.
  static Color band(Brightness brightness) =>
      brightness == Brightness.dark ? bandDark : brand;

  static const radiusLarge = 20.0;
  static const radiusSmall = 12.0;

  /// Rounded top corners of the page sheet under the header band.
  static const radiusSheet = 28.0;

  static ThemeData _build(Brightness brightness) {
    var scheme = ColorScheme.fromSeed(seedColor: brand, brightness: brightness);
    if (brightness == Brightness.dark) {
      // Pure black background with white text; the orange accent stays.
      scheme = scheme.copyWith(
        surface: Colors.black,
        onSurface: Colors.white,
        onSurfaceVariant: const Color(0xFFBDBDBD),
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF0E0E0E),
        surfaceContainer: const Color(0xFF141414),
        surfaceContainerHigh: const Color(0xFF1C1C1C),
        surfaceContainerHighest: const Color(0xFF242424),
        secondaryContainer: const Color(0xFF1C1C1C),
        onSecondaryContainer: Colors.white,
        outline: const Color(0xFF5C5C5C),
        outlineVariant: const Color(0xFF2E2E2E),
      );
    } else {
      // Pearl white background with white cards and near-black text.
      scheme = scheme.copyWith(
        surface: pearl,
        onSurface: const Color(0xFF1C1B1A),
        onSurfaceVariant: const Color(0xFF5F5B56),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: Colors.white,
        surfaceContainerHighest: const Color(0xFFEEEBE5),
        outlineVariant: const Color(0xFFE2DED7),
      );
    }
    final dark = brightness == Brightness.dark;
    final ink = scheme.onSurface;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusSmall),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusSmall),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    final bandColor = band(brightness);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: scheme.surface,
      // A bold colored band with a white title; the page sits on a
      // rounded sheet below it (see BandScaffold).
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: bandColor,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      // Soft white cards with rounded corners and a faint shadow.
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: dark ? cardDark : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: dark ? 0 : 1.5,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      // Pill-shaped main buttons.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          iconColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          padding: buttonPadding,
          foregroundColor: ink,
          side: BorderSide(
            color: dark ? scheme.outline : scheme.outlineVariant,
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          foregroundColor: dark ? Colors.white : scheme.primary,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        side: BorderSide(color: dark ? scheme.outline : scheme.outlineVariant),
        backgroundColor: dark ? Colors.transparent : Colors.white,
        selectedColor: dark
            ? scheme.surfaceContainerHighest
            : scheme.primaryContainer,
        labelStyle: TextStyle(color: ink, fontFamily: fontFamily),
        secondaryLabelStyle: TextStyle(
          color: dark ? Colors.white : scheme.onPrimaryContainer,
          fontFamily: fontFamily,
        ),
        iconTheme: IconThemeData(color: dark ? Colors.white : ink),
        checkmarkColor: dark ? Colors.white : scheme.onPrimaryContainer,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? cardDark : Colors.white,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? cardDark : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? cardDark : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: dark
            ? scheme.surfaceContainerHighest
            : scheme.primaryContainer,
      ),
      // Orange on, white knob.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : (dark ? scheme.outline : Colors.white),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? brand
              : (dark ? scheme.surfaceContainerHighest : scheme.outlineVariant),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Text/background colors for status pills, readable in light and dark.
  static (Color fg, Color bg) statusColors(
    MaterialColor base,
    Brightness brightness,
  ) {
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
