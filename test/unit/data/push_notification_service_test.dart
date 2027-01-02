import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/notification_repository.dart';
import 'package:a_plus/data/services/push_notification_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePushTokenProvider implements PushTokenProvider {
  String? tokenToReturn;
  bool shouldThrow;

  _FakePushTokenProvider({this.tokenToReturn, this.shouldThrow = false});

  @override
  Future<String?> requestToken() async {
    if (shouldThrow) throw StateError('permission denied');
    return tokenToReturn;
  }

  @override
  String get platform => 'ANDROID';

  @override
  String get deviceName => 'Pixel Test';
}

void main() {
  tearDown(AppDependencies.resetForTesting);

  group('PushNotificationService', () {
    test('registers device once per user and unregisters cleanly', () async {
      final repo = InMemoryNotificationRepository(seedDefaults: false);
      final provider = _FakePushTokenProvider(
        tokenToReturn: 'fcm_device_token_1234567890',
      );
      final service = PushNotificationService(
        repository: repo,
        tokenProvider: provider,
      );

      final registered = await service.syncDeviceForUser('user-1');
      expect(registered, isTrue);
      expect(service.registeredToken, equals('fcm_device_token_1234567890'));

      // Chamada repetida com mesmo usuário/token é idempotente
      expect(await service.syncDeviceForUser('user-1'), isTrue);

      await service.unregisterCurrentDevice();
      expect(service.registeredToken, isNull);
    });

    test('never throws when token provider denies permission or returns null', () async {
      final repo = InMemoryNotificationRepository(seedDefaults: false);
      final failing = PushNotificationService(
        repository: repo,
        tokenProvider: _FakePushTokenProvider(shouldThrow: true),
      );
      expect(await failing.syncDeviceForUser('user-1'), isFalse);

      final empty = PushNotificationService(
        repository: repo,
        tokenProvider: _FakePushTokenProvider(tokenToReturn: null),
      );
      expect(await empty.syncDeviceForUser('user-1'), isFalse);
    });

    test('AppDependencies syncs push device on login and unregisters on logout', () async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(
        secureStorage: storage,
        startAuthenticated: false,
      );
      final tokenProvider = _FakePushTokenProvider(
        tokenToReturn: 'fcm_session_token_1234567890',
      );

      final deps = AppDependencies.create(
        useRemoteApi: false,
        secureStorage: storage,
        authRepository: authRepo,
        pushTokenProvider: tokenProvider,
      );
      AppDependencies.initialize(deps);

      expect(deps.pushNotificationService.registeredToken, isNull);

      final loggedIn = await deps.authViewModel.login('josimar@ifpi.edu.br', 'StrongPass#2026');
      expect(loggedIn, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(
        deps.pushNotificationService.registeredToken,
        equals('fcm_session_token_1234567890'),
      );

      await deps.authViewModel.logout();
      expect(deps.pushNotificationService.registeredToken, isNull);
    });
  });
}
