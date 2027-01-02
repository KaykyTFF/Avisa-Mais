import 'dart:async';

import '../../data/services/push_notification_service.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/notifications/viewmodels/notifications_viewmodel.dart';
import '../../features/reports/viewmodels/reports_viewmodel.dart';

/// Sincroniza notificações, fila de moderação e dispositivo push com mudanças de sessão.
void attachSessionSyncCoordinator({
  required AuthViewModel authViewModel,
  required NotificationsViewModel notificationsViewModel,
  required ReportsViewModel reportsViewModel,
  required PushNotificationService pushNotificationService,
}) {
  var lastUserId = authViewModel.currentUser?.id;
  if (authViewModel.isLoggedIn && lastUserId != null) {
    unawaited(pushNotificationService.syncDeviceForUser(lastUserId));
  }

  authViewModel.addListener(() {
    final user = authViewModel.isLoggedIn ? authViewModel.currentUser : null;
    if (user?.id == lastUserId) return;
    lastUserId = user?.id;
    if (user == null) {
      unawaited(pushNotificationService.unregisterCurrentDevice());
      notificationsViewModel.clear();
      reportsViewModel.clear();
      return;
    }
    unawaited(notificationsViewModel.loadNotifications(silent: true));
    unawaited(pushNotificationService.syncDeviceForUser(user.id));
    if (user.canModerate) {
      unawaited(reportsViewModel.loadModerationQueue(silent: true));
    }
  });
}
