import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/security/private_session.dart';

/// Attach only at the verified composition root. Introduces no auth adapter,
/// default session or private route. Listeners must recheck live access.
final class PrivateSessionLifecycle extends WidgetsBindingObserver
    implements Listenable {
  PrivateSessionLifecycle(PrivateSession session)
    : _session = session,
      _binding = WidgetsBinding.instance {
    _subscription = _session.changes.listen((_) {
      if (!_disposed) _notifications.refresh();
    });
    _binding.addObserver(this);
    _applyState(_binding.lifecycleState);
  }

  final PrivateSession _session;
  final WidgetsBinding _binding;
  final _SessionNotifications _notifications = _SessionNotifications();
  late final StreamSubscription<PrivateSessionState> _subscription;
  bool _disposed = false;

  @override
  void addListener(VoidCallback listener) =>
      _notifications.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _notifications.removeListener(listener);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _applyState(state);
  }

  void _applyState(AppLifecycleState? state) {
    if (_disposed) return;
    _session.updateForeground(switch (state) {
      AppLifecycleState.resumed => PrivateForegroundState.foreground,
      AppLifecycleState.inactive => PrivateForegroundState.inactive,
      _ => PrivateForegroundState.background,
    });
    // Lifecycle loss revokes immediately. Editors must not wait for an async
    // session event before clearing a now-invalid draft.
    _notifications.refresh();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _binding.removeObserver(this);
    unawaited(_subscription.cancel());
    _session.updateForeground(PrivateForegroundState.background);
    _notifications.refresh();
    _notifications.dispose();
  }
}

final class _SessionNotifications extends ChangeNotifier {
  void refresh() => notifyListeners();
}
