import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/backup/backup_format.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';

BackupHeader header() => BackupHeader.v1(
  memoryKiB: 32768,
  iterations: 3,
  parallelism: 1,
  salt: Uint8List.fromList(List.generate(16, (i) => i)),
  backupId: Uint8List.fromList(List.generate(16, (i) => i + 16)),
  manifestCiphertextBytes: 128,
);

BackupEntryDescriptor entry(
  String id, {
  BackupEntryKind kind = BackupEntryKind.attachment,
  int bytes = 10,
}) => BackupEntryDescriptor(
  kind: kind,
  id: id,
  plaintextBytes: bytes,
  chunkCount: BackupEntryDescriptor.chunksFor(bytes),
);

void main() {
  test('candidate fixed header encodes canonical bounded fields', () {
    final encoded = header().encode();
    expect(encoded.length, 53);
    expect(encoded.sublist(0, 8), [0x4c, 0x4f, 0x53, 0x42, 1, 1, 1, 0]);
    final decoded = BackupHeader.decode(encoded);
    expect(decoded.memoryKiB, 32768);
    expect(decoded.iterations, 3);
    expect(decoded.parallelism, 1);
    expect(decoded.manifestCiphertextBytes, 128);
    expect(decoded.encode(), encoded);
    decoded.salt.fillRange(0, 16, 255);
    encoded.fillRange(0, 53, 0);
    expect(decoded.salt[0], 0);
    expect(decoded.backupId[0], 16);
  });

  test('header rejects malicious frame and resource parameters before KDF', () {
    final flags = header().encode()..[7] = 1;
    final kdf = header().encode()..[5] = 99;
    final excessiveMemory = header().encode();
    ByteData.sublistView(excessiveMemory).setUint32(8, 0xffffffff, Endian.big);
    final excessiveManifest = header().encode();
    ByteData.sublistView(excessiveManifest)
        .setUint32(49, 0xffffffff, Endian.big);
    for (final bytes in [
      flags,
      kdf,
      excessiveMemory,
      excessiveManifest,
      Uint8List(52),
      Uint8List(54),
    ]) {
      expect(() => BackupHeader.decode(bytes), throwsA(isA<RedactedFailure>()));
    }
  });

  test('manifest rejects unsafe IDs, invalid chunk counts and lengths', () {
    for (final id in ['../x', '/absolute', 'a/b', 'x\\y', '..', 'a\n']) {
      expect(() => entry(id), throwsA(isA<RedactedFailure>()));
    }
    expect(
      () => BackupEntryDescriptor(
        kind: BackupEntryKind.attachment,
        id: 'a',
        plaintextBytes: 0,
        chunkCount: 0,
      ),
      throwsA(isA<RedactedFailure>()),
    );
    expect(
      () => entry('a', bytes: BackupEntryDescriptor.maxEntryBytes + 1),
      throwsA(isA<RedactedFailure>()),
    );
    expect(BackupEntryDescriptor.chunksFor(0), 1);
    expect(BackupEntryDescriptor.chunksFor(1024 * 1024 + 1), 2);
  });

  test('manifest requires one records stream and unique internal IDs', () {
    final records = entry('records', kind: BackupEntryKind.logicalRecords);
    final entries = [records, entry('attachment')];
    final manifest = BackupManifest(schemaVersion: 2, entries: entries);
    entries.clear();
    expect(manifest.entries.length, 2);
    expect(
      () => manifest.requireSupportedSchema(1),
      throwsA(isA<RedactedFailure>()),
    );
    manifest.requireSupportedSchema(2);
    for (final invalid in [
      [entry('a')],
      [records, entry('records')],
      [records, entry('b', kind: BackupEntryKind.logicalRecords)],
    ]) {
      expect(
        () => BackupManifest(schemaVersion: 2, entries: invalid),
        throwsA(isA<RedactedFailure>()),
      );
    }
  });

  test('manifest rejects excessive cumulative bytes', () {
    final entries = [
      entry('records', kind: BackupEntryKind.logicalRecords),
      for (var i = 0; i < 11; i++)
        entry('attachment-$i', bytes: BackupEntryDescriptor.maxEntryBytes),
    ];
    expect(
      () => BackupManifest(schemaVersion: 1, entries: entries),
      throwsA(isA<RedactedFailure>()),
    );
  });
}
