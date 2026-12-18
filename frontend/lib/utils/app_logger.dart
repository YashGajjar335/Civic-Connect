import 'package:flutter/foundation.dart';

/// Lightweight centralized logger using [debugPrint] in debug builds only.
abstract final class AppLogger {
  /// Logs an informational [message] under an optional [tag].
  static void info(String message, {String tag = 'CivicConnect'}) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  /// Logs an error [message] along with optional [error] details.
  static void error(
    String message, {
    Object? error,
    String tag = 'CivicConnect',
  }) {
    if (kDebugMode) {
      debugPrint('[$tag][ERROR] $message${error != null ? ' ($error)' : ''}');
    }
  }
}
