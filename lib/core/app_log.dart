import 'package:flutter/foundation.dart';

/// The only place the app writes logs.
///
/// Never pass reading history, names, locations, tokens or content. Errors are
/// logged by type only, because exception messages can contain any of those.
abstract final class AppLog {
  static void info(String tag, String message) {
    if (kDebugMode) debugPrint('[$tag] $message');
  }

  static void error(String tag, Object error, [StackTrace? stack]) {
    debugPrint('[$tag] ${error.runtimeType}');
    if (kDebugMode && stack != null) debugPrint('$stack');
  }
}
