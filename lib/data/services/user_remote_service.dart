import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/campus_model.dart';
import '../models/user_model.dart';
import 'api_client_service.dart';
import 'media_upload_service.dart';
import 'profile_photo_service.dart';

/// Serviço HTTP e de mídia dedicado ao perfil (`/api/v1/users/me`) e campi (`/api/v1/campuses`).
class UserRemoteService {
  final ApiClientService _http;
  final ProfilePhotoService _photoService;
  List<CampusModel> _cachedCampuses = const [];

  UserRemoteService({
    required ApiClientService apiClient,
    ProfilePhotoService? photoService,
  })  : _http = apiClient,
        _photoService = photoService ?? DeviceProfilePhotoService();

  Future<UserModel> hydrateLocalAvatar(UserModel user) async {
    if (user.avatarUrl != null && user.avatarUrl!.trim().isNotEmpty) {
      return user;
    }
    final localAvatar = await _photoService.readLocalAvatar(user.id);
    if (localAvatar == null || localAvatar.isEmpty) return user;
    return user.copyWith(avatarUrl: localAvatar);
  }

  Future<UserModel> fetchCurrentUser() async {
    final response = await _http.getJson(
      ApiEndpoints.currentUser,
      authenticated: true,
    );
    return hydrateLocalAvatar(UserModel.fromJson(response));
  }

  Future<UserModel> patchCurrentUser({
    String? name,
    String? matricula,
    String? campusName,
    String? campusId,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final resolvedCampusId = campusId ?? _resolveCampusIdByName(campusName);
    final trimmedAvatar = avatarUrl?.trim();
    final response = await _http.patchJson(
      ApiEndpoints.currentUser,
      body: <String, dynamic>{
        if (name != null) 'name': name.trim(),
        if (matricula != null) 'matricula': matricula.trim(),
        'campusId': ?resolvedCampusId,
        if (clearAvatar)
          'avatarUrl': null
        else if (trimmedAvatar != null && trimmedAvatar.isNotEmpty)
          'avatarUrl': trimmedAvatar,
      },
      authenticated: true,
    );
    final updated = UserModel.fromJson(response);
    if (clearAvatar || (trimmedAvatar != null && trimmedAvatar.isNotEmpty)) {
      await _photoService.clearLocalAvatar(updated.id);
      return clearAvatar ? updated.copyWith(clearAvatar: true) : updated;
    }
    return hydrateLocalAvatar(updated);
  }

  Future<String?> selectAvatarDataUri({required bool fromCamera}) =>
      _photoService.pickPhotoDataUri(
        fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery,
      );

  Future<UserModel> saveAvatarDataUri(String dataUri) async {
    var persistedAvatar = dataUri;
    if (dataUri.startsWith('data:image/')) {
      try {
        persistedAvatar = await MediaUploadService.uploadImageDataUri(
          apiClient: _http,
          endpoint: ApiEndpoints.uploadAvatarImage,
          dataUriOrUrl: dataUri,
        );
      } on AppException catch (error) {
        if (error.statusCode != 404) rethrow;
      }
    }
    final updated = await patchCurrentUser(avatarUrl: persistedAvatar);
    await _photoService.saveLocalAvatar(
      updated.id,
      updated.avatarUrl ?? persistedAvatar,
    );
    return updated;
  }

  Future<UserModel?> pickAndSaveAvatar({
    required UserModel currentUser,
    required bool fromCamera,
  }) async {
    final dataUri = await selectAvatarDataUri(fromCamera: fromCamera);
    if (dataUri == null) return null;
    return saveAvatarDataUri(dataUri);
  }

  Future<UserModel> clearAvatar(UserModel currentUser) async {
    await _photoService.clearLocalAvatar(currentUser.id);
    return patchCurrentUser(clearAvatar: true);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _http.postJson(
      ApiEndpoints.currentUserPassword,
      body: <String, dynamic>{
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
      authenticated: true,
    );
  }

  Future<void> suspendAccount() async {
    await _http.postJson(
      ApiEndpoints.currentUserSuspend,
      authenticated: true,
    );
  }

  Future<void> deleteAccount() async {
    await _http.deleteVoid(
      ApiEndpoints.currentUser,
      authenticated: true,
    );
  }

  Future<void> reportUser({required String userId, String reason = ''}) async {
    await _http.postJson(
      ApiEndpoints.reportUser(userId),
      body: <String, dynamic>{'reason': reason.trim()},
      authenticated: true,
    );
  }

  Future<List<CampusModel>> fetchCampuses() async {
    final response = await _http.getJson(
      ApiEndpoints.campuses,
      queryParameters: const <String, String>{'page': '1', 'limit': '100'},
    );
    final rawItems = response['data'];
    if (rawItems is List<dynamic>) {
      final parsed = rawItems
          .whereType<Map<String, dynamic>>()
          .map(CampusModel.fromJson)
          .toList(growable: false);
      if (parsed.isNotEmpty) _cachedCampuses = parsed;
    }
    return _cachedCampuses;
  }

  String? _resolveCampusIdByName(String? campusName) {
    if (campusName == null || campusName.trim().isEmpty) return null;
    final target = campusName.replaceFirst('IFPI - ', '').trim().toLowerCase();
    for (final item in _cachedCampuses) {
      if (item.name.trim().toLowerCase() == target) return item.id;
    }
    return null;
  }
}
