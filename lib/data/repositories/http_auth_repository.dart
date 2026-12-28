import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../core/network/api_endpoints.dart';
import '../models/auth_tokens_model.dart';
import '../models/campus_model.dart';
import '../models/user_model.dart';
import '../services/api_client_service.dart';
import '../services/profile_photo_service.dart';
import '../services/secure_storage_service.dart';
import '../services/user_remote_service.dart';
import 'auth_repository.dart';

/// Implementação HTTP real de [AuthRepository] integrada à `avisa-mais-api`.
class HttpAuthRepository implements AuthRepository {
  final ApiClientService _http;
  final UserRemoteService _userRemote;
  final SecureStorageService _storage;

  UserModel? _currentUser;
  bool _isLoggedIn = false;

  HttpAuthRepository({
    required ApiClientService apiClient,
    required SecureStorageService secureStorage,
    ProfilePhotoService? photoService,
    UserRemoteService? userRemoteService,
  })  : _http = apiClient,
        _userRemote = userRemoteService ??
            UserRemoteService(apiClient: apiClient, photoService: photoService),
        _storage = secureStorage;

  @override
  UserModel? get currentUser => _currentUser;
  @override
  bool get isLoggedIn => _isLoggedIn && _currentUser != null;

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? matricula,
    String? campusId,
  }) =>
      _guard(() async {
        final cleanMatricula = matricula?.trim();
        final response = await _http.postJson(
          ApiEndpoints.authRegister,
          body: <String, dynamic>{
            'name': name.trim(),
            'email': email.trim().toLowerCase(),
            'password': password,
            if (cleanMatricula != null && cleanMatricula.isNotEmpty)
              'matricula': cleanMatricula,
            if (campusId != null && campusId.trim().isNotEmpty)
              'campusId': campusId.trim(),
          },
        );
        final userJson = response['user'];
        if (userJson is! Map<String, dynamic>) {
          throw const FormatException('Missing user in register response.');
        }
        return UserModel.fromJson(userJson);
      });

  @override
  Future<UserModel> verifyEmailOtp({required String email, required String code}) =>
      _guard(() async {
        final response = await _http.postJson(
          ApiEndpoints.authVerifyOtp,
          body: <String, dynamic>{'email': email.trim().toLowerCase(), 'code': code.trim()},
        );
        return _persistSessionResponse(response);
      });

  @override
  Future<String> resendEmailOtp(String email) => _postMessage(
        ApiEndpoints.authResendOtp,
        <String, dynamic>{'email': email.trim().toLowerCase()},
      );

  @override
  Future<UserModel> login(String email, String password) => _authenticate(
        ApiEndpoints.authLogin,
        {'email': email.trim().toLowerCase(), 'password': password},
      );

  @override
  Future<UserModel> loginAsSector(String identifier, String password) => _authenticate(
        ApiEndpoints.authSectorLogin,
        {'identifier': identifier.trim(), 'password': password},
      );

  Future<UserModel> _authenticate(String endpoint, Map<String, dynamic> body) async {
    try {
      return await _persistSessionResponse(await _http.postJson(endpoint, body: body));
    } on AppException catch (error) {
      if (error.statusCode == 401 && error.code == 'UNAUTHORIZED') {
        throw AppException(
          statusCode: 401,
          code: 'INVALID_CREDENTIALS',
          message: error.message,
          details: error.details,
          requestId: error.requestId,
        );
      }
      rethrow;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<void> logout() => _guard(() async {
        final tokens = await _storage.readTokens();
        if (tokens != null && tokens.refreshToken.isNotEmpty) {
          try {
            await _http.postJson(
              ApiEndpoints.authLogout,
              body: <String, dynamic>{'refreshToken': tokens.refreshToken},
            );
          } catch (error) {
            AppLogger.warning('Logout warn', tag: 'AuthRepo', error: error);
          }
        }
        await clearLocalSession();
      });

  @override
  Future<void> suspendAccount() => _guard(() async {
        await _userRemote.suspendAccount();
        await clearLocalSession();
      });

  @override
  Future<void> deleteAccount() => _guard(() async {
        await _userRemote.deleteAccount();
        await clearLocalSession();
      });

  @override
  Future<void> reportUser({required String userId, String reason = ''}) =>
      _guard(() => _userRemote.reportUser(userId: userId, reason: reason));

  @override
  Future<void> clearLocalSession() async {
    try {
      await _storage.clearTokens();
    } finally {
      _currentUser = null;
      _isLoggedIn = false;
    }
  }

  @override
  Future<UserModel?> restoreSession() async {
    try {
      if (await _storage.readTokens() == null) {
        _currentUser = null;
        _isLoggedIn = false;
        return null;
      }
      return await fetchCurrentUser();
    } on AppException catch (error) {
      if (error.isUnauthorized || error.isSessionExpired) {
        await handleSessionExpired();
      }
      rethrow;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<UserModel> fetchCurrentUser() => _guard(() async {
        final user = await _userRemote.fetchCurrentUser();
        _currentUser = user;
        _isLoggedIn = true;
        return user;
      });

  @override
  Future<void> handleSessionExpired() => clearLocalSession();

  @override
  Future<UserModel> updateProfile({
    String? name,
    String? matricula,
    String? campus,
    String? campusId,
    String? avatarUrl,
  }) =>
      _guard(() async {
        final avatar = avatarUrl?.trim();
        final onlyDataAvatar = avatar != null &&
            avatar.startsWith('data:image/') &&
            name == null &&
            matricula == null &&
            campus == null &&
            campusId == null;
        final updated = onlyDataAvatar
            ? await _userRemote.saveAvatarDataUri(avatar)
            : await _userRemote.patchCurrentUser(
                name: name,
                matricula: matricula,
                campusName: campus,
                campusId: campusId,
                avatarUrl: avatarUrl,
              );
        _currentUser = updated;
        _isLoggedIn = true;
        return updated;
      });

  @override
  Future<String?> selectProfilePhotoDataUri({required bool fromCamera}) =>
      _guard(() => _userRemote.selectAvatarDataUri(fromCamera: fromCamera));

  @override
  Future<UserModel?> pickProfilePhoto({required bool fromCamera}) => _guard(() async {
        final user = _currentUser;
        if (user == null) throw AppException.unauthorized();
        final updated = await _userRemote.pickAndSaveAvatar(currentUser: user, fromCamera: fromCamera);
        if (updated != null) _currentUser = updated;
        return updated;
      });

  @override
  Future<UserModel> removeProfilePhoto() => _guard(() async {
        final user = _currentUser;
        if (user == null) throw AppException.unauthorized();
        final updated = await _userRemote.clearAvatar(user);
        _currentUser = updated;
        return updated;
      });

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _guard(() => _userRemote.changePassword(currentPassword: currentPassword, newPassword: newPassword));

  @override
  Future<String> requestPasswordReset(String email) =>
      _postMessage(ApiEndpoints.authForgotPassword, {'email': email.trim().toLowerCase()});

  @override
  Future<String> confirmPasswordReset({required String email, required String code, required String newPassword}) =>
      _postMessage(ApiEndpoints.authResetPassword, {'email': email.trim().toLowerCase(), 'code': code.trim(), 'newPassword': newPassword});

  @override
  Future<List<CampusModel>> fetchCampuses() => _guard(_userRemote.fetchCampuses);

  Future<String> _postMessage(String path, Map<String, dynamic> body) =>
      _guard(() async {
        final res = await _http.postJson(path, body: body);
        return res['message'] is String ? res['message'] as String : 'OK';
      });

  Future<UserModel> _persistSessionResponse(Map<String, dynamic> json) async {
    final userJson = json['user'];
    final tokensJson = json['tokens'];
    if (userJson is! Map<String, dynamic> || tokensJson is! Map<String, dynamic>) {
      throw const FormatException('Invalid auth session response payload.');
    }
    final user = await _userRemote.hydrateLocalAvatar(UserModel.fromJson(userJson));
    await _storage.saveTokens(AuthTokensModel.fromJson(tokensJson));
    _currentUser = user;
    _isLoggedIn = true;
    return user;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
