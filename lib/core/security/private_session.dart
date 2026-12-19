import 'dart:async';

import '../database/encrypted_title_store.dart' show PrivateAccessLease;
import '../errors/redacted_failure.dart';

enum PrivateSessionScope { records, vault }

enum PrivateAuthResult { authenticated, denied, cancelled, unavailable }

/// Production must use the reviewed OS-backed credential/biometric adapter.
/// A key being present or an app preference being true is not authentication.
abstract interface class PrivateAuthenticator {
  Future<PrivateAuthResult> authenticate(PrivateSessionScope scope);
}

enum PrivateSessionState { locked, authenticating, unlocked }

enum PrivateUnlockResult {
  unlocked,
  denied,
  cancelled,
  unavailable,
  interrupted,
  busy,
}

enum PrivateForegroundState { foreground, inactive, background }

/// In-memory authentication and lease owner. Use separate instances for
/// record access and vault access; unlocking one scope never unlocks another.
/// A new process (or a newly created coordinator) always starts locked.
final class PrivateSession {
  PrivateSession({
    required PrivateAuthenticator authenticator,
    required PrivateSessionScope scope,
    required Duration lifetime,
  }) : _authenticator = authenticator,
       _scope = scope,
       _lifetime = lifetime {
    if (lifetime <= Duration.zero) {
      throw ArgumentError.value(lifetime, 'lifetime', 'Must be positive');
    }
  }

  final PrivateAuthenticator _authenticator;
  final PrivateSessionScope _scope;
  final Duration _lifetime;
  final Stopwatch _elapsed = Stopwatch()..start();
  final StreamController<PrivateSessionState> _changes =
      StreamController<PrivateSessionState>.broadcast();

  PrivateForegroundState _foreground = PrivateForegroundState.background;
  PrivateSessionState _state = PrivateSessionState.locked;
  Object? _pendingAttempt;
  bool _promptRunning = false;
  Object? _generation;
  Duration? _expiresAt;
  Timer? _timeout;
  bool _disposed = false;

  /// UI may observe state changes, but must call [requireLease] before access.
  /// Subscribing does not replay the current state.
  Stream<PrivateSessionState> get changes => _changes.stream;

  PrivateSessionState get state {
    _expireIfNeeded();
    return _state;
  }

  Future<PrivateUnlockResult> unlock() async {
    _expireIfNeeded();
    if (_disposed || _foreground != PrivateForegroundState.foreground) {
      return PrivateUnlockResult.interrupted;
    }
    if (_generation != null) return PrivateUnlockResult.unlocked;
    if (_promptRunning) return PrivateUnlockResult.busy;

    final attempt = Object();
    _pendingAttempt = attempt;
    _promptRunning = true;
    _setState(PrivateSessionState.authenticating);
    PrivateAuthResult result;
    try {
      result = await _authenticator.authenticate(_scope);
    } catch (_) {
      result = PrivateAuthResult.unavailable;
    } finally {
      _promptRunning = false;
    }

    // A callback predating a lock, background event or disposal cannot grant
    // access, including if it returns during a later authentication attempt.
    if (_disposed || !identical(_pendingAttempt, attempt)) {
      return PrivateUnlockResult.interrupted;
    }
    _pendingAttempt = null;
    if (_foreground != PrivateForegroundState.foreground) {
      _setState(PrivateSessionState.locked);
      return PrivateUnlockResult.interrupted;
    }
    if (result != PrivateAuthResult.authenticated) {
      _setState(PrivateSessionState.locked);
      return switch (result) {
        PrivateAuthResult.denied => PrivateUnlockResult.denied,
        PrivateAuthResult.cancelled => PrivateUnlockResult.cancelled,
        _ => PrivateUnlockResult.unavailable,
      };
    }

    final generation = Object();
    _generation = generation;
    _expiresAt = _elapsed.elapsed + _lifetime;
    _timeout = Timer(_lifetime, () {
      if (identical(_generation, generation)) lock();
    });
    _setState(PrivateSessionState.unlocked);
    return PrivateUnlockResult.unlocked;
  }

  void updateForeground(PrivateForegroundState next) {
    if (_disposed || _foreground == next) return;
    _foreground = next;
    if (next == PrivateForegroundState.background) {
      lock();
    } else if (next == PrivateForegroundState.inactive &&
        _generation != null) {
      lock();
    }
    // An OS prompt can temporarily make the app inactive. No lease exists
    // during a prompt, and only a success observed while foreground can grant
    // one. Hidden, paused and detached invalidate even pending prompts.
  }

  /// Invalidates all outstanding leases before notifying UI consumers.
  void lock() {
    if (_disposed) return;
    _pendingAttempt = null;
    _generation = null;
    _expiresAt = null;
    _timeout?.cancel();
    _timeout = null;
    _setState(PrivateSessionState.locked);
  }

  PrivateAccessLease requireLease() {
    if (_scope != PrivateSessionScope.records) {
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
    _expireIfNeeded();
    final generation = _generation;
    if (generation == null ||
        _foreground != PrivateForegroundState.foreground ||
        _disposed) {
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
    return _GenerationLease(this, generation);
  }

  void dispose() {
    if (_disposed) return;
    lock();
    _disposed = true;
    _elapsed.stop();
    unawaited(_changes.close());
  }

  void _requireGeneration(Object expected) {
    _expireIfNeeded();
    if (_disposed ||
        _foreground != PrivateForegroundState.foreground ||
        !identical(_generation, expected)) {
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
  }

  void _expireIfNeeded() {
    final deadline = _expiresAt;
    // Guard at point of access as well as on Timer delivery. A stalled event
    // loop cannot keep a logically expired session alive.
    if (deadline != null && _elapsed.elapsed >= deadline) lock();
  }

  void _setState(PrivateSessionState state) {
    if (state == _state) return;
    _state = state;
    _changes.add(state);
  }
}

final class _GenerationLease implements PrivateAccessLease {
  const _GenerationLease(this._session, this._generation);

  final PrivateSession _session;
  final Object _generation;

  @override
  void requireActive() => _session._requireGeneration(_generation);
}
