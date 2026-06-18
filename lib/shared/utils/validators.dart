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

  static bool isValidPhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return false;
    return digits.length >= 7 && digits.length <= 15;
  }

  static String? email(String? value, {String message = 'Invalid email'}) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return isValidEmail(value) ? null : message;
  }

  static String? optionalEmail(
    String? value, {
    String message = 'Invalid email',
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return isValidEmail(v) ? null : message;
  }

  static String? optionalPhone(
    String? value, {
    String message = 'Invalid phone',
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return isValidPhone(v) ? null : message;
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

  static String? minLength(
    String? value, {
    int length = 6,
    String message = 'Too short',
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return message;
    if (v.length < length) {
      return message;
    }
    return null;
  }

  static String? matchField(
    String? value,
    String otherValue, {
    String message = 'Values do not match',
  }) {
    final v = value ?? '';
    if (v.isEmpty) return message;
    if (v != otherValue) return message;
    return null;
  }
}
