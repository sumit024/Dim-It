import 'package:permission_handler/permission_handler.dart';

import '../../domain/services/notification_permission_port.dart';

class NotificationPermissionDataSource implements NotificationPermissionPort {
  @override
  Future<void> ensureRequestedIfNeeded() async {
    final status = await Permission.notification.status;
    if (status.isDenied || status.isRestricted) {
      await Permission.notification.request();
    }
  }
}
