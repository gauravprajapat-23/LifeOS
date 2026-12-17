import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';
import 'package:lifeos/core/permissions/permission_policy.dart';

void main() {
  test('no optional capability can request permission on app launch', () {
    for (final capability in OptionalCapability.values) {
      expect(
        PermissionPolicy.route(capability, ExplicitAction.launch),
        PermissionRequestRoute.reject,
      );
    }
  });

  test('only matching explicit action is eligible', () {
    expect(
      PermissionPolicy.route(
        OptionalCapability.contactImport,
        ExplicitAction.chooseDocument,
      ),
      PermissionRequestRoute.reject,
    );
    expect(
      PermissionPolicy.route(
        OptionalCapability.notifications,
        ExplicitAction.enableReminders,
      ),
      PermissionRequestRoute.runtimePermission,
    );
    expect(
      PermissionPolicy.route(
        OptionalCapability.documentSelection,
        ExplicitAction.chooseDocument,
      ),
      PermissionRequestRoute.systemPicker,
    );
  });

  test('diagnostics accept typed event and failure codes only', () {
    final events = <(DiagnosticOperation, FailureCode)>[];
    final diagnostics = RedactedDiagnostics(
      sink: (operation, code) => events.add((operation, code)),
    );
    diagnostics.failure(
      DiagnosticOperation.recordOpen,
      FailureCode.authenticationFailed,
    );
    expect(events, [
      (DiagnosticOperation.recordOpen, FailureCode.authenticationFailed),
    ]);
  });
}
