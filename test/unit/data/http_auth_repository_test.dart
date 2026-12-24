import 'dart:convert';
import 'dart:typed_data';

import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/models/auth_tokens_model.dart';
import 'package:a_plus/data/repositories/http_auth_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:a_plus/data/services/profile_photo_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _jsonResponse(Object body, int statusCode) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    statusCode,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('HttpApiClientService & HttpAuthRepository', () {
    test('completes register -> EMAIL_NOT_VERIFIED -> OTP verify -> profile sync', () async {
      final storage = InMemorySecureStorageService();
      final mockClient = MockClient((request) async {
        final path = request.url.path;
        final payload = request.body.isNotEmpty
            ? jsonDecode(request.body) as Map<String, dynamic>
            : const <String, dynamic>{};

        if (path == ApiEndpoints.authRegister) {
          return _jsonResponse(
            {
              'user': {
                'id': 'u-100',
                'name': payload['name'],
                'email': payload['email'],
                'matricula': payload['matricula'] ?? '',
                'campus': 'Campus Teresina Central',
                'campusId': 'c-1',
                'role': 'STUDENT',
                'emailVerified': false,
              },
              'message': 'OTP sent',
            },
            201,
          );
        }

        if (path == ApiEndpoints.authLogin && payload['password'] == 'unverified') {
          return _jsonResponse(
            {
              'statusCode': 403,
              'code': 'EMAIL_NOT_VERIFIED',
              'message': 'Email verification is required before logging in.',
              'requestId': 'req-403',
            },
            403,
          );
        }

        if (path == ApiEndpoints.authLogin && payload['password'] == 'wrong') {
          return _jsonResponse(
            {
              'statusCode': 401,
              'code': 'UNAUTHORIZED',
              'message': 'Invalid email or password.',
              'requestId': 'req-401',
            },
            401,
          );
        }

        if (path == ApiEndpoints.authVerifyOtp) {
          return _jsonResponse(
            {
              'user': {
                'id': 'u-100',
                'name': 'Josimar Filho',
                'email': 'josimar@ifpi.edu.br',
                'matricula': '20261111',
                'campus': 'Campus Teresina Central',
                'campusId': 'c-1',
                'role': 'STUDENT',
                'emailVerified': true,
              },
              'tokens': {
                'accessToken': 'jwt-access-1',
                'refreshToken': 'jwt-refresh-1',
                'expiresAt': DateTime.now()
                    .toUtc()
                    .add(const Duration(minutes: 15))
                    .toIso8601String(),
              },
            },
            200,
          );
        }

        if (path == ApiEndpoints.currentUser && request.method == 'PATCH') {
          expect(request.headers['Authorization'], equals('Bearer jwt-access-1'));
          return _jsonResponse(
            {
              'id': 'u-100',
              'name': payload['name'] ?? 'Josimar Filho',
              'email': 'josimar@ifpi.edu.br',
              'matricula': '20261111',
              'campus': 'Campus Parnaíba',
              'campusId': payload['campusId'] ?? 'c-2',
              'role': 'STUDENT',
              'emailVerified': true,
            },
            200,
          );
        }

        return _jsonResponse({'message': 'ok'}, 200);
      });

      final apiClient = HttpApiClientService(
        secureStorage: storage,
        httpClient: mockClient,
        baseUrlOverride: 'http://localhost:8000',
      );
      final repo = HttpAuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final registered = await repo.register(
        name: 'Josimar Filho',
        email: 'josimar@ifpi.edu.br',
        password: 'StrongPass#2026',
        matricula: '20261111',
      );
      expect(registered.emailVerified, isFalse);
      expect(repo.isLoggedIn, isFalse);

      await expectLater(
        () => repo.login('josimar@ifpi.edu.br', 'unverified'),
        throwsA(
          isA<AppException>().having((e) => e.isEmailNotVerified, 'unverified', isTrue),
        ),
      );

      await expectLater(
        () => repo.login('josimar@ifpi.edu.br', 'wrong'),
        throwsA(
          isA<AppException>().having(
            (e) => e.userMessage,
            'invalid credentials msg',
            equals('E-mail ou senha inválidos.'),
          ),
        ),
      );

      final verified = await repo.verifyEmailOtp(
        email: 'josimar@ifpi.edu.br',
        code: '123456',
      );
      expect(verified.emailVerified, isTrue);
      expect(repo.isLoggedIn, isTrue);
      expect((await storage.readTokens())?.accessToken, equals('jwt-access-1'));

      final updated = await repo.updateProfile(
        name: 'Josimar Dev',
        campusId: 'c-2',
      );
      expect(updated.name, equals('Josimar Dev'));
      expect(repo.currentUser?.campus, equals('Campus Parnaíba'));

      await repo.logout();
      expect(repo.isLoggedIn, isFalse);
      expect(await storage.readTokens(), isNull);
      apiClient.dispose();
    });

    test('rotates expired access token transparently via /api/v1/auth/refresh', () async {
      final storage = InMemorySecureStorageService();
      await storage.saveTokens(
        AuthTokensModel(
          accessToken: 'expired-access',
          refreshToken: 'valid-refresh',
          expiresAt: DateTime.now().toUtc().subtract(const Duration(seconds: 5)),
        ),
      );

      var refreshCalled = false;
      final mockClient = MockClient((request) async {
        if (request.url.path == ApiEndpoints.authRefresh) {
          refreshCalled = true;
          return _jsonResponse(
            {
              'accessToken': 'fresh-access',
              'refreshToken': 'fresh-refresh',
              'expiresAt': DateTime.now()
                  .toUtc()
                  .add(const Duration(minutes: 15))
                  .toIso8601String(),
            },
            200,
          );
        }
        if (request.url.path == ApiEndpoints.currentUser) {
          expect(request.headers['Authorization'], equals('Bearer fresh-access'));
          return _jsonResponse(
            {
              'id': 'u-1',
              'name': 'Josimar Filho',
              'email': 'josimar@ifpi.edu.br',
              'matricula': '20261111',
              'campus': 'Campus Teresina Central',
            },
            200,
          );
        }
        return _jsonResponse({}, 404);
      });

      final apiClient = HttpApiClientService(
        secureStorage: storage,
        httpClient: mockClient,
        baseUrlOverride: 'http://localhost:8000',
      );
      final repo = HttpAuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final restored = await repo.restoreSession();
      expect(refreshCalled, isTrue);
      expect(restored?.name, equals('Josimar Filho'));
      expect((await storage.readTokens())?.accessToken, equals('fresh-access'));
      apiClient.dispose();
    });

    test('validates image magic bytes and persists/removes profile photo', () async {
      final pngHeader = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00,
      ]);
      final dataUri = validateAndEncodeImageBytes(pngHeader);
      expect(dataUri, startsWith('data:image/png;base64,'));

      expect(
        () => validateAndEncodeImageBytes(Uint8List.fromList([0x01, 0x02, 0x03])),
        throwsA(isA<AppException>()),
      );

      final storage = InMemorySecureStorageService();
      final photoService = InMemoryProfilePhotoService()
        ..nextPickedDataUri = dataUri;

      const uploadedAvatarUrl =
          'http://localhost:9000/avisa-mais-media/avatars/2026/12/u-photo.png';
      String? savedAvatarUrl;

      final mockClient = MockClient((request) async {
        if (request.url.path == ApiEndpoints.authLogin) {
          return _jsonResponse(
            {
              'user': {
                'id': 'u-photo',
                'name': 'Josimar Filho',
                'email': 'josimar@ifpi.edu.br',
                'matricula': '20261111',
                'campus': 'Campus Teresina Central',
              },
              'tokens': {
                'accessToken': 'jwt-a',
                'refreshToken': 'jwt-r',
              },
            },
            200,
          );
        }
        if (request.url.path == ApiEndpoints.uploadAvatarImage &&
            request.method == 'POST') {
          expect(request.headers['Authorization'], equals('Bearer jwt-a'));
          return _jsonResponse(
            {
              'url': uploadedAvatarUrl,
              'key': 'avatars/2026/12/u-photo.png',
              'contentType': 'image/png',
              'sizeBytes': pngHeader.length,
              'width': 1,
              'height': 1,
            },
            201,
          );
        }
        if (request.url.path == ApiEndpoints.currentUser &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body.containsKey('avatarUrl')) {
            savedAvatarUrl = body['avatarUrl'] as String?;
          }
          return _jsonResponse(
            {
              'id': 'u-photo',
              'name': body['name'] ?? 'Josimar Filho',
              'email': 'josimar@ifpi.edu.br',
              'matricula': '20261111',
              'campus': 'Campus Teresina Central',
              'avatarUrl': savedAvatarUrl,
            },
            200,
          );
        }
        return _jsonResponse({}, 200);
      });

      final apiClient = HttpApiClientService(
        secureStorage: storage,
        httpClient: mockClient,
        baseUrlOverride: 'http://localhost:8000',
      );
      final repo = HttpAuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
        photoService: photoService,
      );

      await repo.login('josimar@ifpi.edu.br', 'StrongPass#2026');
      final picked = await repo.pickProfilePhoto(fromCamera: false);
      expect(picked?.avatarUrl, equals(uploadedAvatarUrl));

      // Editing name keeps uploaded MinIO/S3 photo intact
      final renamed = await repo.updateProfile(name: 'Josimar Filho');
      expect(renamed.avatarUrl, equals(uploadedAvatarUrl));

      // Removing photo clears avatarUrl on backend and currentUser
      final cleared = await repo.removeProfilePhoto();
      expect(cleared.avatarUrl, isNull);
      apiClient.dispose();
    });
  });
}
