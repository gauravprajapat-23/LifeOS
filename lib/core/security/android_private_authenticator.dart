import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'private_session.dart';

/// Android 11+ implementation paired with the gated framework prompt.
/// No route or provider instantiates it yet.
final class AndroidPrivateAuthenticator implements PrivateAuthenticator {
  const AndroidPrivateAuthenticator({
    MethodChannel channel = const MethodChannel(
      'lifeos.security/private_auth.v1',
    ),
  }) : _channel = channel; // ignore: prefer_initializing_formals

  final MethodChannel _channel;

  @override
  Future<PrivateAuthResult> authenticate(PrivateSessionScope scope) async {
    if (!Platform.isAndroid) return PrivateAuthResult.unavailable;
    final binding = WidgetsBinding.instance;
    if (binding.lifecycleState != AppLifecycleState.resumed) {
      return PrivateAuthResult.cancelled;
    }
    final fence = _ForegroundFence();
    binding.addObserver(fence);
    try {
      final decision = await _channel
          .invokeMethod<String>('authenticate', {'scope': scope.name})
          .timeout(const Duration(seconds: 65));
      if (fence.interrupted) return PrivateAuthResult.cancelled;
      if (decision == 'authenticated') {
        // Android can report success immediately before the prompt releases
        // window focus. Allow a brief return from inactive, never a return
        // after hidden, paused or detached.
        if (binding.lifecycleState == AppLifecycleState.inactive) {
          await fence.returned.future.timeout(const Duration(seconds: 2));
        }
        return !fence.interrupted &&
                binding.lifecycleState == AppLifecycleState.resumed
            ? PrivateAuthResult.authenticated
            : PrivateAuthResult.cancelled;
      }
      return switch (decision) {
        'cancelled' => PrivateAuthResult.cancelled,
        'denied' => PrivateAuthResult.denied,
        _ => PrivateAuthResult.unavailable,
      };
    } on TimeoutException {
      return PrivateAuthResult.cancelled;
    } catch (_) {
      return PrivateAuthResult.unavailable;
    } finally {
      binding.removeObserver(fence);
    }
  }
}

final class _ForegroundFence extends WidgetsBindingObserver {
  bool interrupted = false;
  final returned = Completer<void>();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) return;
    if (state != AppLifecycleState.resumed) interrupted = true;
    if (!returned.isCompleted) returned.complete();
  }
}
