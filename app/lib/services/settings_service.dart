import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/enums.dart';

/// Saved app settings.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.textScale = 1.0,
    this.reminderMinutes = 60,
    this.defaultLechonPrice = 0,
    this.defaultDeliveryFee = 0,
    this.dessertPrices = const {},
    this.askedNotificationPermission = false,
  });

  final ThemeMode themeMode;
  final double textScale;

  /// Minutes before an order is due to send a reminder (0 = off).
  final int reminderMinutes;
  final double defaultLechonPrice;
  final double defaultDeliveryFee;
  final Map<Dessert, double> dessertPrices;
  final bool askedNotificationPermission;
}

/// Reads/writes settings with shared_preferences (stored on the phone).
class SettingsService {
  SettingsService([this._injected]);
  final SharedPreferencesAsync? _injected;
  SharedPreferencesAsync? _created;

  // Created on first use, so building the service never touches the plugin.
  SharedPreferencesAsync get _prefs =>
      _injected ?? (_created ??= SharedPreferencesAsync());

  static const _theme = 'theme_mode';
  static const _scale = 'text_scale';
  static const _reminder = 'reminder_minutes';
  static const _lechon = 'price_lechon';
  static const _delivery = 'price_delivery_fee';
  static const _asked = 'asked_notification_permission';
  static String _dessertKey(Dessert d) => 'price_dessert_${d.name}';

  Future<AppSettings> load() async {
    final theme = await _prefs.getString(_theme);
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme,
          orElse: () => ThemeMode.system),
      textScale: await _prefs.getDouble(_scale) ?? 1.0,
      reminderMinutes: await _prefs.getInt(_reminder) ?? 60,
      defaultLechonPrice: await _prefs.getDouble(_lechon) ?? 0,
      defaultDeliveryFee: await _prefs.getDouble(_delivery) ?? 0,
      dessertPrices: {
        for (final d in Dessert.values)
          d: await _prefs.getDouble(_dessertKey(d)) ?? 0,
      },
      askedNotificationPermission: await _prefs.getBool(_asked) ?? false,
    );
  }

  Future<void> setThemeMode(ThemeMode m) => _prefs.setString(_theme, m.name);
  Future<void> setTextScale(double v) => _prefs.setDouble(_scale, v);
  Future<void> setReminderMinutes(int v) => _prefs.setInt(_reminder, v);
  Future<void> setDefaultLechonPrice(double v) => _prefs.setDouble(_lechon, v);
  Future<void> setDefaultDeliveryFee(double v) =>
      _prefs.setDouble(_delivery, v);
  Future<void> setDessertPrice(Dessert d, double v) =>
      _prefs.setDouble(_dessertKey(d), v);
  Future<void> setAskedNotificationPermission() => _prefs.setBool(_asked, true);
}
