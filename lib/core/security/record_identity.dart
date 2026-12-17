import '../errors/redacted_failure.dart';

/// A stable context for cryptographic substitution protection.
/// Namespace, record ID and field are ASCII identifiers, not user text.
final class RecordIdentity {
  RecordIdentity({
    required this.namespace,
    required this.recordId,
    required this.field,
  }) {
    _validate(namespace, 64);
    _validate(recordId, 128);
    _validate(field, 64);
  }

  final String namespace;
  final String recordId;
  final String field;

  static final RegExp _identifier = RegExp(r'^[A-Za-z0-9_.:-]+$');

  static void _validate(String value, int maxLength) {
    if (value.isEmpty || value.length > maxLength) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final match = _identifier.matchAsPrefix(value);
    if (match == null || match.end != value.length) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  Map<String, Object> toChannelArguments() => {
    'namespace': namespace,
    'recordId': recordId,
    'field': field,
  };
}
