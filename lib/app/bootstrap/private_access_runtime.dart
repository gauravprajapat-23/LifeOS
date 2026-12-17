import 'package:flutter/foundation.dart';

import '../../core/database/encrypted_title_store.dart' show PrivateAccessLease;
import '../../core/errors/redacted_failure.dart';
import '../../core/security/android_private_authenticator.dart';
import '../../core/security/life_os_crypto_channel.dart';
import '../../core/security/private_session.dart';
import 'private_session_lifecycle.dart';

/// Source-only owner for private access. Do not add it to startup, the router
/// or providers until the Android, permission and recovery gates are accepted.
/// Construct from the future protected feature composition root after Flutter
/// binding initialization; dispose after the last private consumer detaches.
final class PrivateAccessRuntime {
  factory PrivateAccessRuntime.staged({
    required RecordCrypto recordCrypto,
    required Duration recordsLifetime,
    required Duration vaultLifetime,
  }) {
    if (recordsLifetime <= Duration.zero || vaultLifetime <= Duration.zero) {
      throw ArgumentError('Private session lifetimes must be positive');
    }
    const authenticator = AndroidPrivateAuthenticator();
    return PrivateAccessRuntime._(
      recordCrypto,
      PrivateSession(
        authenticator: authenticator,
        scope: PrivateSessionScope.records,
        lifetime: recordsLifetime,
      ),
      PrivateSession(
        authenticator: authenticator,
        scope: PrivateSessionScope.vault,
        lifetime: vaultLifetime,
      ),
    );
  }

  PrivateAccessRuntime._(this._crypto, this._records, this._vault) {
    _recordLifecycle = PrivateSessionLifecycle(_records);
    _vaultLifecycle = PrivateSessionLifecycle(_vault);
    recordChanges = Listenable.merge([_recordLifecycle, _approvalChanges]);
  }

  final RecordCrypto _crypto;
  final PrivateSession _records;
  final PrivateSession _vault;
  late final PrivateSessionLifecycle _recordLifecycle;
  late final PrivateSessionLifecycle _vaultLifecycle;
  final _ApprovalChanges _approvalChanges = _ApprovalChanges();
  PrivateAccessLease? _approvedLease;
  bool _recordsBusy = false;
  bool _closed = false;

  /// Includes OS/background changes and the post-authentication key check.
  /// Observe using requireRecordsLease(); listeners do not grant access.
  late final Listenable recordChanges;

  Listenable get vaultChanges => _vaultLifecycle;

  Future<PrivateUnlockResult> unlockRecords() async {
    if (_closed) return PrivateUnlockResult.interrupted;
    if (_recordsBusy) return PrivateUnlockResult.busy;
    _recordsBusy = true;
    try {
      final result = await _records.unlock();
      if (_closed) return PrivateUnlockResult.interrupted;
      if (result != PrivateUnlockResult.unlocked) return result;

      // Capture this exact session before the asynchronous check. If the app
      // locks in the meantime, a later unlock cannot renew this old lease.
      final lease = _records.requireLease();
      final keyState = await _crypto.inspectState();
      if (_closed) return PrivateUnlockResult.interrupted;
      lease.requireActive();
      if (keyState != CryptoState.ready) {
        lockRecords();
        return PrivateUnlockResult.unavailable;
      }

      _approvedLease = lease;
      _approvalChanges.refresh();
      return PrivateUnlockResult.unlocked;
    } on RedactedFailure catch (failure) {
      if (failure.code == FailureCode.permissionDenied || _closed) {
        return PrivateUnlockResult.interrupted;
      }
      lockRecords();
      return PrivateUnlockResult.unavailable;
    } catch (_) {
      lockRecords();
      return PrivateUnlockResult.unavailable;
    } finally {
      _recordsBusy = false;
    }
  }

  PrivateAccessLease requireRecordsLease() {
    final lease = _approvedLease;
    if (_closed || lease == null) {
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
    lease.requireActive();
    return lease;
  }

  /// Vault authentication is a separate session. It does not issue record
  /// access or a vault data capability: vault storage is not yet composed.
  Future<PrivateUnlockResult> unlockVault() async {
    if (_closed) return PrivateUnlockResult.interrupted;
    final result = await _vault.unlock();
    return _closed ? PrivateUnlockResult.interrupted : result;
  }

  void lockRecords() {
    if (_closed) return;
    _approvedLease = null;
    _records.lock();
    _approvalChanges.refresh();
  }

  void lockVault() {
    if (!_closed) _vault.lock();
  }

  void lockAll() {
    lockRecords();
    lockVault();
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    _approvedLease = null;
    _recordLifecycle.dispose();
    _vaultLifecycle.dispose();
    _approvalChanges.dispose();
    _records.dispose();
    _vault.dispose();
  }
}

final class _ApprovalChanges extends ChangeNotifier {
  void refresh() => notifyListeners();
}
