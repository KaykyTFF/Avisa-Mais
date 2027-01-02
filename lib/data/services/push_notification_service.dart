import 'package:flutter/foundation.dart';

import '../../core/logging/app_logger.dart';
import '../repositories/notification_repository.dart';

/// Provedor abstrato de token push (permite plugar FCM sem acoplar o domínio).
abstract interface class PushTokenProvider {
  Future<String?> requestToken();
  String get platform;
  String get deviceName;
}

/// Implementação segura padrão quando o SDK nativo de Push ainda não está ativo.
class DefaultPushTokenProvider implements PushTokenProvider {
  static const String _configuredToken = String.fromEnvironment('PUSH_DEVICE_TOKEN');

  @override
  Future<String?> requestToken() async {
    final trimmed = _configuredToken.trim();
    return trimmed.length >= 16 ? trimmed : null;
  }

  @override
  String get platform {
    if (kIsWeb) return 'WEB';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'IOS',
      TargetPlatform.android => 'ANDROID',
      _ => 'WEB',
    };
  }

  @override
  String get deviceName {
    if (kIsWeb) return 'Flutter Web';
    return 'Flutter ${defaultTargetPlatform.name}';
  }
}

/// Encapsula o registro/remoção do dispositivo push junto à `avisa-mais-api`.
///
/// Falhas de permissão ou rede nunca interrompem login/logout do usuário.
class PushNotificationService {
  final NotificationRepository _repository;
  final PushTokenProvider _tokenProvider;

  String? _registeredToken;
  String? _registeredUserId;

  PushNotificationService({
    required this._repository,
    PushTokenProvider? tokenProvider,
  }) : _tokenProvider = tokenProvider ?? DefaultPushTokenProvider();

  String? get registeredToken => _registeredToken;

  Future<bool> syncDeviceForUser(String userId) async {
    try {
      final rawToken = await _tokenProvider.requestToken();
      final token = rawToken?.trim() ?? '';
      if (token.length < 16) return false;
      if (_registeredUserId == userId && _registeredToken == token) return true;

      await _repository.registerPushDevice(
        token: token,
        platform: _tokenProvider.platform,
        deviceName: _tokenProvider.deviceName,
      );
      _registeredToken = token;
      _registeredUserId = userId;
      return true;
    } catch (error) {
      AppLogger.warning(
        'Push device registration skipped due to non-fatal failure',
        tag: 'PushNotificationService',
        error: error,
      );
      return false;
    }
  }

  Future<void> unregisterCurrentDevice() async {
    final token = _registeredToken;
    _registeredToken = null;
    _registeredUserId = null;
    if (token == null || token.isEmpty) return;

    try {
      await _repository.unregisterPushDevice(token);
    } catch (error) {
      AppLogger.warning(
        'Push device unregistration failed non-fatally',
        tag: 'PushNotificationService',
        error: error,
      );
    }
  }
}
