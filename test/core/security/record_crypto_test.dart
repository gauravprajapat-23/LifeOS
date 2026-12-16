import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';
import 'package:lifeos/core/security/record_envelope.dart';
import 'package:lifeos/core/security/record_identity.dart';

Matcher failure(FailureCode code) =>
    isA<RedactedFailure>().having((failure) => failure.code, 'code', code);

Uint8List structuralEnvelope(int plaintextBytes) {
  final bytes = Uint8List(plaintextBytes + RecordEnvelope.overheadBytes);
  bytes.setRange(0, 9, [0x4c, 0x4f, 0x53, 0x45, 1, 0, 0, 0, 1]);
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const native = MethodChannel('lifeos.security/records.v1');
  const crypto = LifeOsCryptoChannel();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final identity = RecordIdentity(
    namespace: 'diary',
    recordId: 'synthetic-01',
    field: 'content',
  );

  tearDown(() {
    messenger.setMockMethodCallHandler(native, null);
  });

  test('record identity accepts stable identifiers only', () {
    expect(identity.toChannelArguments(), {
      'namespace': 'diary',
      'recordId': 'synthetic-01',
      'field': 'content',
    });
    for (final invalid in [
      '',
      '../private',
      'user text',
      'x\n',
      'न',
      List.filled(129, 'a').join(),
    ]) {
      expect(
        () => RecordIdentity(namespace: 'diary', recordId: invalid, field: 'a'),
        throwsA(failure(FailureCode.invalidInput)),
      );
    }
  });

  test('envelope structural parser rejects unsupported and bounded input', () {
    RecordEnvelope.validate(structuralEnvelope(0));
    final changedVersion = structuralEnvelope(4)..[4] = 2;
    expect(
      () => RecordEnvelope.validate(changedVersion),
      throwsA(failure(FailureCode.unsupportedFormat)),
    );
    final changedGeneration = structuralEnvelope(4)..[8] = 2;
    expect(
      () => RecordEnvelope.validate(changedGeneration),
      throwsA(failure(FailureCode.unsupportedFormat)),
    );
    for (final length in [
      RecordEnvelope.overheadBytes - 1,
      RecordEnvelope.maxEnvelopeBytes + 1,
    ]) {
      expect(
        () => RecordEnvelope.validate(Uint8List(length)),
        throwsA(failure(FailureCode.invalidInput)),
      );
    }
  });

  test('state inspection and sealing never auto-initialize', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(native, (call) async {
      calls.add(call.method);
      if (call.method == 'state') return 'uninitialized';
      throw PlatformException(code: 'not_initialized', message: 'private');
    });
    expect(await crypto.inspectState(), CryptoState.uninitialized);
    await expectLater(
      crypto.seal(identity, Uint8List.fromList([7])),
      throwsA(failure(FailureCode.notInitialized)),
    );
    expect(calls, ['state', 'seal']);
  });

  test(
    'explicit initialize operation is not combined with key creation retry',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(native, (call) async {
        calls.add(call.method);
        throw PlatformException(code: 'already_initialized');
      });
      await expectLater(
        crypto.initializeFreshStore(),
        throwsA(failure(FailureCode.alreadyInitialized)),
      );
      expect(calls, ['initializeFreshStore']);
    },
  );

  test(
    'native encryption request includes all substitution context fields',
    () async {
      messenger.setMockMethodCallHandler(native, (call) async {
        expect(call.method, 'seal');
        expect(call.arguments, {
          'namespace': 'diary',
          'recordId': 'synthetic-01',
          'field': 'content',
          'bytes': Uint8List.fromList([1, 2]),
        });
        // Structural mock only, not authenticated encryption.
        return structuralEnvelope(2);
      });
      final bytes = Uint8List.fromList([1, 2]);
      final envelope = await crypto.seal(identity, bytes);
      expect(envelope.length, 2 + RecordEnvelope.overheadBytes);
      expect(bytes, [1, 2]);
    },
  );

  test('malformed envelope never reaches native channel', () async {
    var calls = 0;
    messenger.setMockMethodCallHandler(native, (call) async {
      calls++;
      return null;
    });
    await expectLater(
      crypto.open(identity, Uint8List(5)),
      throwsA(failure(FailureCode.invalidInput)),
    );
    await expectLater(
      crypto.seal(identity, Uint8List(RecordEnvelope.maxPlaintextBytes + 1)),
      throwsA(failure(FailureCode.invalidInput)),
    );
    expect(calls, 0);
  });

  test(
    'authentication failure carries no platform message or details',
    () async {
      messenger.setMockMethodCallHandler(native, (_) async {
        throw PlatformException(
          code: 'authentication_failed',
          message: 'synthetic private content',
          details: {'key': 'must not leak'},
        );
      });
      try {
        await crypto.open(identity, structuralEnvelope(1));
        fail('Expected native authentication failure');
      } on RedactedFailure catch (error) {
        expect(error.code, FailureCode.authenticationFailed);
        expect(error.toString(), 'LifeOS failure: authenticationFailed');
      }
    },
  );

  test('unsupported plugin fails closed without plaintext fallback', () async {
    await expectLater(
      crypto.seal(identity, Uint8List.fromList([2])),
      throwsA(failure(FailureCode.securityUnavailable)),
    );
  });

  test(
    'malformed native reply cannot be returned as successful content',
    () async {
      messenger.setMockMethodCallHandler(native, (_) async => Uint8List(0));
      await expectLater(
        crypto.open(identity, structuralEnvelope(1)),
        throwsA(failure(FailureCode.securityUnavailable)),
      );
    },
  );
}
