import 'dart:typed_data';

import '../errors/redacted_failure.dart';

/// Proposed P01 portable backup format v1. Parsing is intentionally bounded and
/// independent of password processing. P16 still must implement/review KDF,
/// AEAD manifest authentication, chunk encryption and restore activation.
/// A well-formed header is NOT evidence that any backup content is authentic.
final class BackupHeader {
  BackupHeader.v1({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
    required Uint8List salt,
    required Uint8List backupId,
    required this.manifestCiphertextBytes,
  }) : _salt = _fixed16(salt),
       _backupId = _fixed16(backupId) {
    if (memoryKiB < 19456 ||
        memoryKiB > 131072 ||
        iterations < 2 ||
        iterations > 10 ||
        parallelism < 1 ||
        parallelism > 4 ||
        manifestCiphertextBytes < 16 ||
        manifestCiphertextBytes > maxManifestCiphertextBytes) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  static Uint8List _fixed16(Uint8List bytes) {
    if (bytes.length != 16) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    return Uint8List.fromList(bytes);
  }

  // These candidate bounds are not measured KDF settings for production.
  static const int encodedBytes = 53;
  static const int maxManifestCiphertextBytes = 8 * 1024 * 1024;
  static const int version = 1;
  static const int argon2id = 1;
  static const int aes256Gcm = 1;
  static const List<int> _magic = [0x4c, 0x4f, 0x53, 0x42];

  final int memoryKiB;
  final int iterations;
  final int parallelism;
  final int manifestCiphertextBytes;
  final Uint8List _salt;
  final Uint8List _backupId;

  Uint8List get salt => Uint8List.fromList(_salt);
  Uint8List get backupId => Uint8List.fromList(_backupId);

  /// Authenticate these exact canonical bytes as part of the manifest AAD.
  Uint8List encode() {
    final bytes = Uint8List(encodedBytes);
    bytes.setRange(0, 4, _magic);
    bytes[4] = version;
    bytes[5] = argon2id;
    bytes[6] = aes256Gcm;
    bytes[7] = 0; // Reserved; reject unsupported flags.
    final data = ByteData.sublistView(bytes);
    data.setUint32(8, memoryKiB, Endian.big);
    data.setUint32(12, iterations, Endian.big);
    bytes[16] = parallelism;
    bytes.setRange(17, 33, _salt);
    bytes.setRange(33, 49, _backupId);
    data.setUint32(49, manifestCiphertextBytes, Endian.big);
    return bytes;
  }

  /// Call on exactly the fixed-length header slice, before invoking a KDF.
  static BackupHeader decode(Uint8List bytes) {
    if (bytes.length != encodedBytes) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) {
        throw const RedactedFailure(FailureCode.unsupportedFormat);
      }
    }
    if (bytes[4] != version ||
        bytes[5] != argon2id ||
        bytes[6] != aes256Gcm ||
        bytes[7] != 0) {
      throw const RedactedFailure(FailureCode.unsupportedFormat);
    }
    final data = ByteData.sublistView(bytes);
    return BackupHeader.v1(
      memoryKiB: data.getUint32(8, Endian.big),
      iterations: data.getUint32(12, Endian.big),
      parallelism: bytes[16],
      salt: Uint8List.sublistView(bytes, 17, 33),
      backupId: Uint8List.sublistView(bytes, 33, 49),
      manifestCiphertextBytes: data.getUint32(49, Endian.big),
    );
  }
}

enum BackupEntryKind { logicalRecords, attachment }

/// Manifest metadata only. IDs are internal identifiers, never extraction
/// paths. The actual parser must authenticate the manifest before validating and
/// accepting these values; this class cannot stand in for that authentication.
final class BackupEntryDescriptor {
  BackupEntryDescriptor({
    required this.kind,
    required this.id,
    required this.plaintextBytes,
    required this.chunkCount,
  }) {
    if (id.isEmpty || id.length > 128) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final match = _objectId.matchAsPrefix(id);
    if (match == null ||
        match.end != id.length ||
        plaintextBytes < 0 ||
        plaintextBytes > maxEntryBytes ||
        chunkCount != chunksFor(plaintextBytes)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  static const int chunkBytes = 1024 * 1024;
  static const int maxEntryBytes = 1024 * 1024 * 1024;
  static final RegExp _objectId = RegExp(r'^[A-Za-z0-9_-]+$');

  /// Empty entries still require one authenticated terminal chunk.
  static int chunksFor(int bytes) =>
      bytes == 0 ? 1 : (bytes + chunkBytes - 1) ~/ chunkBytes;

  final BackupEntryKind kind;
  final String id;
  final int plaintextBytes;
  final int chunkCount;
}

/// Structural manifest validation and resource limits. No public restore UI or
/// activation is supplied by this P01 contract.
final class BackupManifest {
  BackupManifest({
    required this.schemaVersion,
    required List<BackupEntryDescriptor> entries,
  }) : entries = _boundedEntries(entries) {
    if (schemaVersion < 1 || schemaVersion > 0x7fffffff) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final identifiers = <String>{};
    var records = 0;
    var total = 0;
    for (final entry in this.entries) {
      if (!identifiers.add(entry.id)) {
        throw const RedactedFailure(FailureCode.invalidInput);
      }
      if (entry.kind == BackupEntryKind.logicalRecords) {
        records++;
      }
      total += entry.plaintextBytes;
      if (total > maxPlaintextBytes) {
        throw const RedactedFailure(FailureCode.invalidInput);
      }
    }
    if (records != 1) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  static List<BackupEntryDescriptor> _boundedEntries(
    List<BackupEntryDescriptor> entries,
  ) {
    if (entries.isEmpty || entries.length > maxEntries) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    return List.unmodifiable(entries);
  }

  static const int maxEntries = 10000;
  static const int maxPlaintextBytes = 10 * 1024 * 1024 * 1024;
  final int schemaVersion;
  final List<BackupEntryDescriptor> entries;

  /// Called before staging, against the actual highest schema that a verified
  /// migration runner supports. Authentication and domain validation remain
  /// independent mandatory restore steps.
  void requireSupportedSchema(int maximum) {
    if (maximum < 1 || schemaVersion > maximum) {
      throw const RedactedFailure(FailureCode.unsupportedFormat);
    }
  }
}
