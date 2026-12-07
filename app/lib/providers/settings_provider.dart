import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../models/enums.dart';
import '../services/settings_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider([SettingsService? service])
      : _service = service ?? SettingsService();
  final SettingsService _service;

  ThemeMode themeMode = ThemeMode.system;
  double textScale = 1.0;
  int reminderMinutes = 60;
  double defaultLechonPrice = 0;
  double defaultDeliveryFee = 0;
  Map<Dessert, double> dessertPrices = {for (final d in Dessert.values) d: 0};
  bool askedNotificationPermission = false;

  Future<void> load() async {
    try {
      final s = await _service.load();
      themeMode = s.themeMode;
      textScale = s.textScale
          .clamp(AppConstants.textScaleMin, AppConstants.textScaleMax);
      reminderMinutes = s.reminderMinutes;
      defaultLechonPrice = s.defaultLechonPrice;
      defaultDeliveryFee = s.defaultDeliveryFee;
      dessertPrices = {...dessertPrices, ...s.dessertPrices};
      askedNotificationPermission = s.askedNotificationPermission;
    } catch (e) {
      debugPrint('Could not load settings: $e');
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _service.setThemeMode(mode);
  }

  Future<void> setTextScale(double scale) async {
    textScale = (scale * 100).round() / 100;
    textScale =
        textScale.clamp(AppConstants.textScaleMin, AppConstants.textScaleMax);
    notifyListeners();
    await _service.setTextScale(textScale);
  }

  Future<void> setReminderMinutes(int minutes) async {
    reminderMinutes = minutes;
    notifyListeners();
    await _service.setReminderMinutes(minutes);
  }

  Future<void> setDefaultLechonPrice(double v) async {
    defaultLechonPrice = v;
    notifyListeners();
    await _service.setDefaultLechonPrice(v);
  }

  Future<void> setDefaultDeliveryFee(double v) async {
    defaultDeliveryFee = v;
    notifyListeners();
    await _service.setDefaultDeliveryFee(v);
  }

  Future<void> setDessertPrice(Dessert d, double v) async {
    dessertPrices = {...dessertPrices, d: v};
    notifyListeners();
    await _service.setDessertPrice(d, v);
  }

  Future<void> markAskedNotificationPermission() async {
    askedNotificationPermission = true;
    await _service.setAskedNotificationPermission();
  }
}
