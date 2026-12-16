/// Failure messages and diagnostics contain only explicitly enumerated codes.
/// Do not attach raw exceptions, user data, paths, or platform messages.
enum FailureCode {
  invalidInput,
  notInitialized,
  alreadyInitialized,
  authenticationFailed,
  securityUnavailable,
  corruptData,
  permissionDenied,
  unsupportedFormat,
  insufficientSpace,
  cancelled,
  ioFailure,
  unexpected,
}

final class RedactedFailure implements Exception {
  const RedactedFailure(this.code);

  final FailureCode code;

  @override
  String toString() => 'LifeOS failure: ${code.name}';
}

enum DiagnosticOperation {
  cryptoState,
  cryptoInitialization,
  recordSeal,
  recordOpen,
  backupValidation,
  restoreValidation,
  permissionRequest,
}

typedef RedactedDiagnosticSink = void Function(
  DiagnosticOperation operation,
  FailureCode code,
);

/// Opt-in local diagnostics receive codes only, never exception objects or text.
/// Implementations of [sink] must not upload these events automatically.
final class RedactedDiagnostics {
  const RedactedDiagnostics({this.sink});

  final RedactedDiagnosticSink? sink;

  void failure(DiagnosticOperation operation, FailureCode code) {
    sink?.call(operation, code);
  }
}
