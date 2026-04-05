abstract class NotificationPermissionPort {
  /// Ensures notification permission is requested when the platform requires it.
  Future<void> ensureRequestedIfNeeded();
}
