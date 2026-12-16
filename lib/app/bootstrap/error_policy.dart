import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Do not send uncaught exception strings, stack traces or user data into
/// automatic release diagnostics. Debug tooling remains available for
/// synthetic fixtures; private modules still need an end-to-end log audit.
void configureReleaseErrorPolicy() {
  if (!kReleaseMode) return;
  FlutterError.onError = (_) {
    developer.log('framework_error', name: 'lifeos');
  };
  PlatformDispatcher.instance.onError = (_, __) {
    developer.log('uncaught_error', name: 'lifeos');
    return true;
  };
  ErrorWidget.builder = (_) => const Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: Text('This part of LifeOS could not be displayed.')),
  );
}
