import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Logs uncaught errors and replaces the blank grey error box with a message.
void installErrorHandlers() {
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
    AppLog.error('flutter', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLog.error('platform', error, stack);
    return true;
  };
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const Directionality(
      textDirection: TextDirection.ltr,
      child: Material(child: ErrorStateView()),
    );
  }
}
