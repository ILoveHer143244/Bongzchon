/// Form field validators. Each returns an error message or null when valid.
class Validators {
  Validators._();

  static String? required(String? value, [String what = 'This']) =>
      (value == null || value.trim().isEmpty) ? '$what is required' : null;

  /// Optional phone number: 7–13 digits, may contain spaces, dashes or +.
  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (!RegExp(r'^\+?[\d\s\-()]+$').hasMatch(v)) {
      return 'Use numbers only, e.g. 0917 123 4567';
    }
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 13) {
      return 'That number looks too short or too long';
    }
    return null;
  }

  /// Amount in pesos (0 or more). Empty is allowed unless [required].
  static String? money(String? value, {bool required = false}) {
    final v = value?.trim().replaceAll(',', '') ?? '';
    if (v.isEmpty) return required ? 'Enter an amount' : null;
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid amount';
    if (n < 0) return 'Amount cannot be negative';
    return null;
  }

  /// Positive decimal like a weight. Empty is allowed.
  static String? positiveNumber(String? value) {
    final v = value?.trim().replaceAll(',', '') ?? '';
    if (v.isEmpty) return null;
    final n = double.tryParse(v);
    if (n == null || n <= 0) return 'Enter a number greater than 0';
    return null;
  }

  static double parseMoney(String? value) =>
      double.tryParse(value?.trim().replaceAll(',', '') ?? '') ?? 0;

  static double? parseOptional(String? value) =>
      double.tryParse(value?.trim().replaceAll(',', '') ?? '');
}
