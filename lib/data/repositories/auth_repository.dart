import '../../core/errors/app_exception.dart';
import '../models/auth_tokens_model.dart';
import '../models/campus_model.dart';
import '../models/user_model.dart';
import '../services/profile_photo_service.dart';
import '../services/secure_storage_service.dart';

/// Contrato do repositório de autenticação e perfil do usuário.
abstract interface class AuthRepository {
  UserModel? get currentUser;
  bool get isLoggedIn;

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? matricula,
    String? campusId,
  });

  Future<UserModel> verifyEmailOtp({
    required String email,
    required String code,
  });

  Future<String> resendEmailOtp(String email);
  Future<UserModel> login(String email, String password);
  Future<void> logout();
  Future<void> suspendAccount();
  Future<void> deleteAccount();
  Future<void> clearLocalSession();
  Future<UserModel?> restoreSession();
  Future<UserModel> fetchCurrentUser();
  Future<void> handleSessionExpired();

  Future<UserModel> updateProfile({
    String? name,
    String? matricula,
    String? campus,
    String? campusId,
    String? avatarUrl,
  });

  Future<String?> selectProfilePhotoDataUri({required bool fromCamera});
  Future<UserModel?> pickProfilePhoto({required bool fromCamera});
  Future<UserModel> removeProfilePhoto();

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<String> requestPasswordReset(String email);

  Future<String> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<List<CampusModel>> fetchCampuses();
}

/// Implementação local em memória de [AuthRepository] para testes offline/isolados.
class InMemoryAuthRepository implements AuthRepository {
  final SecureStorageService _storage;
  final ProfilePhotoService _photoService;

  UserModel? _currentUser;
  bool _isLoggedIn;

  InMemoryAuthRepository({
    required SecureStorageService secureStorage,
    ProfilePhotoService? photoService,
    bool startAuthenticated = true,
  })  : _storage = secureStorage,
        _photoService = photoService ?? InMemoryProfilePhotoService(),
        _isLoggedIn = startAuthenticated,
        _currentUser = startAuthenticated ? _defaultUser : null;

  static const UserModel _defaultUser = UserModel(
    id: 'usr_01',
    name: 'Kayky Rocha',
    email: 'kayky.rocha@aluno.ifpi.edu.br',
    matricula: '20241014040055',
    campus: 'Campus Teresina Central',
  );

  static const List<CampusModel> _defaultCampuses =
      CampusModel.defaultIfpiCampuses;

  @override
  UserModel? get currentUser => _currentUser;

  @override
  bool get isLoggedIn => _isLoggedIn;

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    String? matricula,
    String? campusId,
  }) async {
    final matchedCampus = _defaultCampuses
        .where((c) => c.id == campusId)
        .map((c) => c.name)
        .firstOrNull;
    return UserModel(
      id: 'usr_local_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().toLowerCase(),
      matricula: (matricula ?? '').trim(),
      campus: matchedCampus ?? '',
      campusId: campusId,
      emailVerified: false,
    );
  }

  @override
  Future<UserModel> verifyEmailOtp({required String email, required String code}) =>
      login(email, 'verified-otp-session');

  @override
  Future<String> resendEmailOtp(String email) async => 'Novo código enviado para $email.';

  @override
  Future<UserModel> login(String email, String password) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || password.trim().isEmpty) {
      throw AppException.validation(
        details: const ['Informe e-mail e senha para entrar.'],
      );
    }

    try {
      final tokens = AuthTokensModel(
        accessToken: 'local_access_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'local_refresh_${DateTime.now().millisecondsSinceEpoch}',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      );
      await _storage.saveTokens(tokens);

      _currentUser = (_currentUser ?? _defaultUser).copyWith(
        email: normalizedEmail,
        emailVerified: true,
      );
      _isLoggedIn = true;
      return _currentUser!;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _storage.clearTokens();
      _isLoggedIn = false;
      _currentUser = null;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<void> suspendAccount() => logout();

  @override
  Future<void> deleteAccount() async {
    final uid = _currentUser?.id;
    if (uid != null) await _photoService.clearLocalAvatar(uid);
    await logout();
  }

  @override
  Future<void> clearLocalSession() => logout();

  @override
  Future<UserModel?> restoreSession() async {
    try {
      final tokens = await _storage.readTokens();
      if (tokens == null) {
        _isLoggedIn = false;
        _currentUser = null;
        return null;
      }
      if (tokens.isExpired) {
        await _storage.clearTokens();
        _isLoggedIn = false;
        _currentUser = null;
        throw AppException.sessionExpired();
      }
      _currentUser ??= _defaultUser;
      _isLoggedIn = true;
      return _currentUser;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<UserModel> fetchCurrentUser() async {
    final user = _currentUser;
    if (!_isLoggedIn || user == null) throw AppException.unauthorized();
    return user;
  }

  @override
  Future<void> handleSessionExpired() async {
    try {
      await _storage.clearTokens();
    } finally {
      _isLoggedIn = false;
      _currentUser = null;
    }
  }

  @override
  Future<UserModel> updateProfile({
    String? name,
    String? matricula,
    String? campus,
    String? campusId,
    String? avatarUrl,
  }) async {
    final user = _currentUser;
    if (user == null) throw AppException.unauthorized();
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      await _photoService.saveLocalAvatar(user.id, avatarUrl.trim());
    }
    _currentUser = user.copyWith(
      name: name,
      matricula: matricula,
      campus: campus,
      campusId: campusId,
      avatarUrl: avatarUrl,
    );
    return _currentUser!;
  }

  @override
  Future<String?> selectProfilePhotoDataUri({required bool fromCamera}) =>
      _photoService.pickPhotoDataUri(fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery);

  @override
  Future<UserModel?> pickProfilePhoto({required bool fromCamera}) async {
    final user = _currentUser;
    if (user == null) throw AppException.unauthorized();
    final picked = await selectProfilePhotoDataUri(fromCamera: fromCamera);
    if (picked == null) return null;
    await _photoService.saveLocalAvatar(user.id, picked);
    _currentUser = user.copyWith(avatarUrl: picked);
    return _currentUser;
  }

  @override
  Future<UserModel> removeProfilePhoto() async {
    final user = _currentUser;
    if (user == null) throw AppException.unauthorized();
    await _photoService.clearLocalAvatar(user.id);
    _currentUser = user.copyWith(clearAvatar: true);
    return _currentUser!;
  }

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    if (currentPassword == newPassword) {
      throw AppException.validation(details: const ['A nova senha deve ser diferente da senha atual.']);
    }
  }

  @override
  Future<String> requestPasswordReset(String email) async => 'Código de recuperação enviado.';

  @override
  Future<String> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async => 'Senha redefinida com sucesso.';

  @override
  Future<List<CampusModel>> fetchCampuses() async => _defaultCampuses;
}
