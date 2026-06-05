/// Reusable form-field validators returning `null` when valid or an error
/// message string when invalid (the convention used by [FormField]).
class Validators {
  Validators._();

  /// Validates a monetary token value: required, numeric, > 0,
  /// at most two decimal places.
  static String? tokenValue(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 'Value is required';
    }
    final value = double.tryParse(input.trim());
    if (value == null) return 'Enter a valid number';
    if (value <= 0) return 'Value must be greater than 0';
    final parts = input.trim().split('.');
    if (parts.length == 2 && parts[1].length > 2) {
      return 'Max 2 decimal places';
    }
    return null;
  }

  /// Validates optional metadata: at most 200 characters.
  static String? metadata(String? input) {
    if (input == null || input.isEmpty) return null;
    if (input.length > 200) return 'Max 200 characters';
    return null;
  }

  /// Validates a display name: required, 2–30 characters.
  static String? displayName(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 'Name is required';
    }
    final trimmed = input.trim();
    if (trimmed.length < 2) return 'Name is too short';
    if (trimmed.length > 30) return 'Name is too long';
    return null;
  }

  /// Validates a 6-digit PIN.
  static String? pin(String? input) {
    if (input == null || input.isEmpty) return 'PIN is required';
    if (input.length != 6) return 'PIN must be 6 digits';
    if (!RegExp(r'^\d{6}$').hasMatch(input)) return 'Digits only';
    return null;
  }

  /// Validates an expiry date is in the future when provided.
  static String? expiryDate(DateTime? date) {
    if (date == null) return null;
    if (!date.isAfter(DateTime.now())) return 'Expiry must be in the future';
    return null;
  }
}
