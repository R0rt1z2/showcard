import 'dart:developer' as developer;

abstract final class AppLogger {
  static bool enabled = true;

  static void info(String message, {String name = 'showcard'}) {
    if (enabled) developer.log(message, name: name, level: 800);
  }

  static void warn(String message, {Object? error, String name = 'showcard'}) {
    if (enabled) developer.log(message, name: name, level: 900, error: error);
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'showcard',
  }) {
    if (enabled) {
      developer.log(
        message,
        name: name,
        level: 1000,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
