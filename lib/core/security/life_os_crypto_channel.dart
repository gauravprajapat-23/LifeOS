import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../errors/redacted_failure.dart';
import 'record_envelope.dart';
import 'record_identity.dart';

enum CryptoState { uninitialized, ready, unavailable }

/// Record crypto port. Vault streaming and authenticated session guards are
/// separate required features; this interface alone does not provide them.
abstract interface class RecordCrypto {
  Future<CryptoState> inspectState();

  /// Explicit fresh-store initialization only. A caller MUST first prove that
  /// there is no prior encrypted data generation to preserve. Do not invoke
  /// after any key, authentication, storage, or data-integrity failure.
  Future<void> initializeFreshStore();

  Future<Uint8List> seal(RecordIdentity identity, Uint8List plaintext);

  Future<Uint8List> open(RecordIdentity identity, Uint8List envelope);
}

/// Android Keystore + AES-GCM record crypto. Unsupported platform or native
/// failures fail closed; no plaintext, generated fallback key or reset path.
final class LifeOsCryptoChannel implements RecordCrypto {
  const LifeOsCryptoChannel({
    MethodChannel channel = const MethodChannel('lifeos.security/records.v1'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<CryptoState> inspectState() async {
    final response = await _invoke<String>('state');
    return switch (response) {
      'uninitialized' => CryptoState.uninitialized,
      'ready' => CryptoState.ready,
      _ => CryptoState.unavailable,
    };
  }

  @override
  Future<void> initializeFreshStore() async {
    await _invoke<void>('initializeFreshStore');
  }

  @override
  Future<Uint8List> seal(
    RecordIdentity identity,
    Uint8List plaintext,
  ) async {
    if (plaintext.length > RecordEnvelope.maxPlaintextBytes) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final result = await _transform('seal', identity, plaintext);
    RecordEnvelope.validate(result);
    if (result.length != plaintext.length + RecordEnvelope.overheadBytes) {
      throw const RedactedFailure(FailureCode.securityUnavailable);
    }
    return result;
  }

  @override
  Future<Uint8List> open(
    RecordIdentity identity,
    Uint8List envelope,
  ) async {
    RecordEnvelope.validate(envelope);
    final result = await _transform('open', identity, envelope);
    if (result.length != envelope.length - RecordEnvelope.overheadBytes) {
      result.fillRange(0, result.length, 0);
      throw const RedactedFailure(FailureCode.securityUnavailable);
    }
    return result;
  }

  Future<Uint8List> _transform(
    String method,
    RecordIdentity identity,
    Uint8List bytes,
  ) async {
    final input = Uint8List.fromList(bytes);
    try {
      final response = await _invoke<Uint8List>(method, {
        ...identity.toChannelArguments(),
        'bytes': input,
      });
      if (response == null) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return response;
    } finally {
      // Best effort only: Dart/platform channel may hold other copies.
      input.fillRange(0, input.length, 0);
    }
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      throw const RedactedFailure(FailureCode.securityUnavailable);
    } on PlatformException catch (failure) {
      // Do not preserve message, details or stack trace from the platform.
      throw RedactedFailure(switch (failure.code) {
        'invalid_input' => FailureCode.invalidInput,
        'not_initialized' => FailureCode.notInitialized,
        'already_initialized' => FailureCode.alreadyInitialized,
        'authentication_failed' => FailureCode.authenticationFailed,
        'unsupported_format' => FailureCode.unsupportedFormat,
        _ => FailureCode.securityUnavailable,
      });
    } catch (_) {
      throw const RedactedFailure(FailureCode.securityUnavailable);
    }
  }
}
