import 'package:flutter/foundation.dart';

class LoggerService {
  void info(String message) => debugPrint('[INFO] $message');

  void warn(String message) => debugPrint('[WARN] $message');

  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    debugPrint('[ERROR] $message');
    if (error != null) {
      debugPrint('  error: $error');
    }
    if (stackTrace != null) {
      debugPrint('  stack: $stackTrace');
    }
  }

  // TODO: Forward logs to Crashlytics/Sentry when enabled.
}
