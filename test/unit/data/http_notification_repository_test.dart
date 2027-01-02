import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/data/repositories/http_notification_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient implements ApiClientService {
  String? lastPath;
  Map<String, String>? lastQuery;
  Map<String, dynamic>? lastBody;
  bool? lastAuthenticated;
  Map<String, dynamic> getResponse = const {};
  Map<String, dynamic> patchResponse = const {};
  Map<String, dynamic> postResponse = const {};
  Object? errorToThrow;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async {
    lastPath = path;
    lastQuery = queryParameters;
    lastAuthenticated = authenticated;
    if (errorToThrow != null) throw errorToThrow!;
    return getResponse;
  }

  @override
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    lastPath = path;
    lastAuthenticated = authenticated;
    if (errorToThrow != null) throw errorToThrow!;
    return patchResponse;
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    lastPath = path;
    lastBody = body;
    lastAuthenticated = authenticated;
    if (errorToThrow != null) throw errorToThrow!;
    return postResponse;
  }

  @override
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<void> deleteVoid(String path, {bool authenticated = true}) async {}

  @override
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  void dispose() {}
}

void main() {
  group('HttpNotificationRepository', () {
    test('fetchNotifications calls GET /api/v1/notifications with filters and parses page', () async {
      final api = _FakeApiClient()
        ..getResponse = {
          'unreadCount': 2,
          'data': [
            {
              'id': 'notif-1',
              'type': 'STATUS_CHANGED',
              'title': 'Status atualizado',
              'message': 'Sua ocorrência foi resolvida.',
              'issueId': 'issue-1',
              'isRead': false,
              'readAt': null,
              'createdAt': '2026-12-24T12:00:00Z',
            },
          ],
          'meta': {'total': 1, 'page': 1, 'limit': 20, 'totalPages': 1},
        };
      final repo = HttpNotificationRepository(apiClient: api);

      final page = await repo.fetchNotifications(unreadOnly: true, page: 1, limit: 20);

      expect(api.lastPath, equals('/api/v1/notifications'));
      expect(api.lastAuthenticated, isTrue);
      expect(api.lastQuery, equals({'page': '1', 'limit': '20', 'unreadOnly': 'true'}));
      expect(page.unreadCount, equals(2));
      expect(page.total, equals(1));
      expect(page.items.single.id, equals('notif-1'));
      expect(page.items.single.type, equals('STATUS_CHANGED'));
      expect(page.items.single.issueId, equals('issue-1'));
      expect(page.items.single.isRead, isFalse);
    });

    test('markAsRead calls PATCH /api/v1/notifications/{id}/read', () async {
      final api = _FakeApiClient()
        ..patchResponse = {
          'id': 'notif-1',
          'type': 'NEW_COMMENT',
          'title': 'Novo comentário',
          'message': 'Equipe respondeu sua ocorrência.',
          'issueId': 'issue-1',
          'isRead': true,
          'readAt': '2026-12-24T12:05:00Z',
          'createdAt': '2026-12-24T12:00:00Z',
        };
      final repo = HttpNotificationRepository(apiClient: api);

      final updated = await repo.markAsRead('notif-1');

      expect(api.lastPath, equals('/api/v1/notifications/notif-1/read'));
      expect(api.lastAuthenticated, isTrue);
      expect(updated.isRead, isTrue);
      expect(updated.readAt, isNotNull);
    });

    test('markAllAsRead calls POST /api/v1/notifications/read-all and returns markedCount', () async {
      final api = _FakeApiClient()..postResponse = {'markedCount': 4};
      final repo = HttpNotificationRepository(apiClient: api);

      final count = await repo.markAllAsRead();

      expect(api.lastPath, equals('/api/v1/notifications/read-all'));
      expect(api.lastAuthenticated, isTrue);
      expect(count, equals(4));
    });

    test('registerPushDevice calls POST /api/v1/notifications/devices', () async {
      final api = _FakeApiClient()
        ..postResponse = {
          'id': 'dev-1',
          'platform': 'ANDROID',
          'deviceName': 'Pixel 8',
          'tokenPreview': 'fcm_to...7890',
          'isActive': true,
          'lastSeenAt': '2027-01-02T12:00:00Z',
          'createdAt': '2027-01-02T12:00:00Z',
        };
      final repo = HttpNotificationRepository(apiClient: api);

      final device = await repo.registerPushDevice(
        token: 'fcm_token_valid_1234567890',
        platform: 'ANDROID',
        deviceName: 'Pixel 8',
      );

      expect(api.lastPath, equals('/api/v1/notifications/devices'));
      expect(api.lastAuthenticated, isTrue);
      expect(api.lastBody, equals({
        'token': 'fcm_token_valid_1234567890',
        'platform': 'ANDROID',
        'deviceName': 'Pixel 8',
      }));
      expect(device.id, equals('dev-1'));
      expect(device.tokenPreview, equals('fcm_to...7890'));
    });

    test('unregisterPushDevice calls POST /api/v1/notifications/devices/unregister', () async {
      final api = _FakeApiClient()..postResponse = {'removed': true};
      final repo = HttpNotificationRepository(apiClient: api);

      final removed = await repo.unregisterPushDevice('fcm_token_valid_1234567890');

      expect(api.lastPath, equals('/api/v1/notifications/devices/unregister'));
      expect(api.lastAuthenticated, isTrue);
      expect(api.lastBody, equals({'token': 'fcm_token_valid_1234567890'}));
      expect(removed, isTrue);
    });

    test('wraps transport errors in AppException', () async {
      final api = _FakeApiClient()..errorToThrow = StateError('boom');
      final repo = HttpNotificationRepository(apiClient: api);

      await expectLater(
        repo.fetchNotifications(),
        throwsA(isA<AppException>()),
      );
    });
  });
}
