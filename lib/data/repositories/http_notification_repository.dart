import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/notification_model.dart';
import '../models/push_device_model.dart';
import '../services/api_client_service.dart';
import 'notification_repository.dart';

/// Implementação HTTP real de [NotificationRepository] integrada a `/api/v1/notifications`.
class HttpNotificationRepository implements NotificationRepository {
  final ApiClientService _http;

  HttpNotificationRepository({required ApiClientService apiClient})
      : _http = apiClient;

  @override
  Future<NotificationPageModel> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final res = await _http.getJson(
        ApiEndpoints.notifications,
        queryParameters: <String, String>{
          'page': '$page',
          'limit': '$limit',
          if (unreadOnly) 'unreadOnly': 'true',
        },
        authenticated: true,
      );
      return NotificationPageModel.fromJson(res);
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<NotificationModel> markAsRead(String notificationId) async {
    try {
      final res = await _http.patchJson(
        ApiEndpoints.notificationRead(notificationId),
        authenticated: true,
      );
      return NotificationModel.fromJson(res);
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<int> markAllAsRead() async {
    try {
      final res = await _http.postJson(
        ApiEndpoints.notificationsReadAll,
        authenticated: true,
      );
      return res['markedCount'] is int ? res['markedCount'] as int : 0;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<PushDeviceModel> registerPushDevice({
    required String token,
    required String platform,
    String deviceName = '',
  }) async {
    try {
      final res = await _http.postJson(
        ApiEndpoints.notificationDevices,
        body: <String, dynamic>{
          'token': token,
          'platform': platform,
          if (deviceName.trim().isNotEmpty) 'deviceName': deviceName.trim(),
        },
        authenticated: true,
      );
      return PushDeviceModel.fromJson(res);
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<bool> unregisterPushDevice(String token) async {
    try {
      final res = await _http.postJson(
        ApiEndpoints.notificationDevicesUnregister,
        body: <String, dynamic>{'token': token},
        authenticated: true,
      );
      return res['removed'] is bool ? res['removed'] as bool : false;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
