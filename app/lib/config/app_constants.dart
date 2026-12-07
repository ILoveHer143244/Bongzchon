class AppConstants {
  AppConstants._();

  static const appName = 'Bongzchon';
  static const appVersion = '1.0.0';

  /// Food package prices (0 = no package).
  static const foodPackages = [0, 1500, 2500, 3500];

  /// Order reminder choices in minutes (0 = off).
  static const reminderChoices = [0, 30, 60, 120, 240, 1440];

  /// Quick cooking-time buttons, in minutes.
  static const timerPresets = [60, 120, 180, 240, 300];
  static const defaultTimerMinutes = 240;

  /// Font size steps for the font resizer.
  static const textScaleMin = 0.85;
  static const textScaleMax = 1.6;
  static const textScaleStep = 0.15;

  static String textScaleLabel(double scale) {
    if (scale < 0.95) return 'Small';
    if (scale < 1.1) return 'Normal';
    if (scale < 1.25) return 'Large';
    if (scale < 1.4) return 'Larger';
    if (scale < 1.55) return 'Extra large';
    return 'Huge';
  }
}
