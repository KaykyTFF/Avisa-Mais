import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/models/user_model.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:a_plus/data/services/media_upload_service.dart';
import 'package:a_plus/data/services/profile_photo_service.dart';
import 'package:a_plus/data/services/user_remote_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUploadApiClient implements ApiClientService {
  String? lastMultipartPath;
  String? lastFieldName;
  String? lastFilename;
  List<int>? lastBytes;
  String? lastPatchPath;
  Map<String, dynamic>? lastPatchBody;
  Map<String, dynamic> multipartResponse = const {};
  Map<String, dynamic> patchResponse = const {};

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    lastPatchPath = path;
    lastPatchBody = body;
    return patchResponse;
  }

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
  }) async {
    lastMultipartPath = path;
    lastFieldName = fieldName;
    lastBytes = bytes;
    lastFilename = filename;
    return multipartResponse;
  }

  @override
  void dispose() {}
}

void main() {
  group('MediaUploadService & UserRemoteService avatar upload', () {
    test('uploads data URI image via multipart and passes remote URLs through', () async {
      final api = _FakeUploadApiClient();
      const uploadedUrl =
          'http://localhost:9000/avisa-mais-media/issues/2026/12/abc.jpg';
      api.multipartResponse = const {'url': uploadedUrl};

      final direct = await MediaUploadService.uploadImageDataUri(
        apiClient: api,
        endpoint: ApiEndpoints.uploadIssueImage,
        dataUriOrUrl: 'https://cdn.ifpi.edu.br/existing.jpg',
      );
      expect(direct, equals('https://cdn.ifpi.edu.br/existing.jpg'));
      expect(api.lastMultipartPath, isNull);

      final result = await MediaUploadService.uploadImageDataUri(
        apiClient: api,
        endpoint: ApiEndpoints.uploadIssueImage,
        dataUriOrUrl: 'data:image/jpeg;base64,/9j/4AAQ',
      );
      expect(result, equals(uploadedUrl));
      expect(api.lastMultipartPath, equals(ApiEndpoints.uploadIssueImage));
      expect(api.lastFieldName, equals('file'));
      expect(api.lastFilename, equals('upload.jpg'));
      expect(api.lastBytes, isNotEmpty);

      expect(
        () => MediaUploadService.uploadImageDataUri(
          apiClient: api,
          endpoint: ApiEndpoints.uploadIssueImage,
          dataUriOrUrl: 'data:application/pdf;base64,JVBERi0=',
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('uploads picked profile avatar to /uploads/avatars and patches /users/me', () async {
      final api = _FakeUploadApiClient();
      const avatarUrl =
          'http://localhost:9000/avisa-mais-media/avatars/2026/12/avatar.png';
      api.multipartResponse = const {'url': avatarUrl};
      api.patchResponse = const {
        'id': 'u-1',
        'name': 'Maria Silva',
        'email': 'maria@ifpi.edu.br',
        'matricula': '20260011',
        'campus': 'Campus Teresina Central',
        'role': 'STUDENT',
        'avatarUrl': avatarUrl,
        'emailVerified': true,
      };

      final photoService = InMemoryProfilePhotoService(
        nextPickedDataUri: 'data:image/png;base64,iVBORw0KGgo=',
      );
      final remote = UserRemoteService(
        apiClient: api,
        photoService: photoService,
      );

      const currentUser = UserModel(
        id: 'u-1',
        name: 'Maria Silva',
        email: 'maria@ifpi.edu.br',
        matricula: '20260011',
        campus: 'Campus Teresina Central',
      );

      final updated = await remote.pickAndSaveAvatar(
        currentUser: currentUser,
        fromCamera: false,
      );

      expect(api.lastMultipartPath, equals(ApiEndpoints.uploadAvatarImage));
      expect(api.lastFilename, equals('upload.png'));
      expect(api.lastPatchPath, equals(ApiEndpoints.currentUser));
      expect(api.lastPatchBody, equals({'avatarUrl': avatarUrl}));
      expect(updated?.avatarUrl, equals(avatarUrl));
    });
  });
}
