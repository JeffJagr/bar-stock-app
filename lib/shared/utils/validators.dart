part of '../../app.dart';

class Validators {
  static String? requiredField(String? value, {String message = 'Required'}) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  static bool isValidEmail(String value) {
    final email = value.trim();
    if (email.isEmpty) return false;
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    return regex.hasMatch(email);
  }

  static String? email(String? value, {String message = 'Invalid email'}) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return isValidEmail(value) ? null : message;
  }

  static String? pin(
    String? value, {
    int length = 4,
    String message = 'Invalid PIN',
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return message;
    final regex = RegExp('^\\d{$length}\$');
    return regex.hasMatch(v) ? null : message;
  }
}
