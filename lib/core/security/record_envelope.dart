import 'dart:typed_data';

import '../errors/redacted_failure.dart';

/// LOSE v1: magic(4), version(1), generation(4 BE), IV(12), ciphertext+tag.
/// Android computes the authentication tag and validates all AAD. These checks
/// are structural only; they are not evidence that ciphertext is authentic.
abstract final class RecordEnvelope {
  static const int maxPlaintextBytes = 1024 * 1024;
  static const int headerBytes = 9;
  static const int nonceBytes = 12;
  static const int tagBytes = 16;
  static const int overheadBytes = headerBytes + nonceBytes + tagBytes;
  static const int maxEnvelopeBytes = maxPlaintextBytes + overheadBytes;

  static const List<int> _magic = [0x4c, 0x4f, 0x53, 0x45];

  static void validate(Uint8List bytes) {
    if (bytes.length < overheadBytes || bytes.length > maxEnvelopeBytes) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) {
        throw const RedactedFailure(FailureCode.unsupportedFormat);
      }
    }
    if (bytes[4] != 1 ||
        ByteData.sublistView(bytes).getUint32(5, Endian.big) != 1) {
      throw const RedactedFailure(FailureCode.unsupportedFormat);
    }
  }
}
