/// Optional native capability requests are never part of mandatory startup.
/// Platform permission availability and revocation still require native tests.
enum OptionalCapability {
  notifications,
  contactImport,
  deviceCalendar,
  cameraCapture,
  voiceRecording,
  healthConnectImport,
  documentSelection,
}

enum ExplicitAction {
  launch,
  enableReminders,
  importContacts,
  linkCalendar,
  captureImage,
  recordVoice,
  importHealthData,
  chooseDocument,
}

enum PermissionRequestRoute { reject, runtimePermission, systemPicker }

abstract final class PermissionPolicy {
  static PermissionRequestRoute route(
    OptionalCapability capability,
    ExplicitAction action,
  ) {
    // Android's Storage Access Framework is used for document selection; it
    // must not request a broad device storage permission.
    return switch ((capability, action)) {
      (OptionalCapability.notifications, ExplicitAction.enableReminders) ||
      (OptionalCapability.contactImport, ExplicitAction.importContacts) ||
      (OptionalCapability.deviceCalendar, ExplicitAction.linkCalendar) ||
      (OptionalCapability.cameraCapture, ExplicitAction.captureImage) ||
      (OptionalCapability.voiceRecording, ExplicitAction.recordVoice) ||
      (
        OptionalCapability.healthConnectImport,
        ExplicitAction.importHealthData,
      ) => PermissionRequestRoute.runtimePermission,
      (OptionalCapability.documentSelection, ExplicitAction.chooseDocument) =>
        PermissionRequestRoute.systemPicker,
      _ => PermissionRequestRoute.reject,
    };
  }
}
