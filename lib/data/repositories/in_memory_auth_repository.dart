import '../../core/errors/app_exception.dart';
import '../models/auth_tokens_model.dart';
import '../models/campus_model.dart';
import '../models/user_model.dart';
import '../services/local_data_store_service.dart';
import '../services/profile_photo_service.dart';
import '../services/secure_storage_service.dart';
import 'auth_repository.dart';
import 'local_sector_accounts.dart';

/// Implementação local em memória de [AuthRepository] para testes offline/isolados.
class InMemoryAuthRepository implements AuthRepository {
  final SecureStorageService _storage;
  final ProfilePhotoService _photoService;
  final LocalDataStoreService _localStore;

  UserModel? _currentUser;
  bool _isLoggedIn;

  InMemoryAuthRepository({
    required SecureStorageService secureStorage,
    ProfilePhotoService? photoService,
    LocalDataStoreService? localStore,
    bool startAuthenticated = true,
  })  : _storage = secureStorage,
        _photoService = photoService ?? InMemoryProfilePhotoService(),
        _localStore = localStore ?? InMemoryLocalDataStoreService(),
        _isLoggedIn = startAuthenticated,
        _currentUser = startAuthenticated ? _defaultUser : null;

  static const UserModel _defaultUser = UserModel(
    id: 'usr_01',
    name: 'Kayky Rocha',
    email: 'kayky.rocha@aluno.ifpi.edu.br',
    matricula: '20241014040055',
    campus: 'Campus Paulistana',
    campusId: 'c1',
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
    final matchedCampus = _defaultCampuses.where((c) => c.id == campusId).map((c) => c.name).firstOrNull;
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
  Future<String> resendEmailOtp(String email) async =>
      'Novo código enviado para $email.';

  @override
  Future<UserModel> login(String email, String password) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || password.trim().isEmpty) {
      throw AppException.validation(details: const ['Informe e-mail e senha para entrar.']);
    }
    try {
      final candidate = (_currentUser ?? _defaultUser).copyWith(email: normalizedEmail, emailVerified: true);
      final banned = await _localStore.readBannedUserIds();
      if (banned.contains(candidate.id)) {
        throw const AppException(
          statusCode: 403,
          code: 'ACCOUNT_REMOVED',
          message: 'Esta conta foi removida do aplicativo após denúncia.',
        );
      }
      await _storage.saveTokens(_createLocalTokens('local'));
      _currentUser = candidate;
      _isLoggedIn = true;
      return _currentUser!;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<UserModel> loginAsSector(String identifier, String password) async {
    final account = LocalSectorAccounts.authenticate(identifier, password);
    await _storage.saveTokens(_createLocalTokens('sector'));
    _currentUser = account;
    _isLoggedIn = true;
    return account;
  }

  AuthTokensModel _createLocalTokens(String prefix) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return AuthTokensModel(
      accessToken: '${prefix}_access_$ts',
      refreshToken: '${prefix}_refresh_$ts',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
    );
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
  Future<void> suspendAccount() async {
    if (_currentUser?.role.toUpperCase() == 'STAFF') {
      throw const AppException(statusCode: 403, code: 'SECTOR_ACCOUNT_PROTECTED', message: 'Contas de setores não podem ser suspensas.');
    }
    await logout();
  }

  @override
  Future<void> deleteAccount() async {
    if (_currentUser?.role.toUpperCase() == 'STAFF') {
      throw const AppException(statusCode: 403, code: 'SECTOR_ACCOUNT_PROTECTED', message: 'Contas de setores não podem ser excluídas.');
    }
    final uid = _currentUser?.id;
    if (uid != null) await _photoService.clearLocalAvatar(uid);
    await logout();
  }

  @override
  Future<void> reportUser({required String userId, String reason = ''}) async {
    final actor = _currentUser;
    if (actor == null || !actor.isSectorManager) {
      throw const AppException(statusCode: 403, code: 'FORBIDDEN', message: 'Acesso negado.');
    }
    if (actor.id == userId) {
      throw AppException.validation(details: const ['Você não pode denunciar a própria conta.']);
    }
    final banned = await _localStore.readBannedUserIds();
    banned.add(userId);
    await _localStore.saveBannedUserIds(banned);
    await _photoService.clearLocalAvatar(userId);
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
    if (user.role.toUpperCase() == 'STAFF' && (name != null || avatarUrl != null)) {
      throw const AppException(
        statusCode: 403,
        code: 'SECTOR_PROFILE_READONLY',
        message: 'Perfis de setor não podem alterar o nome nem a foto de perfil.',
      );
    }
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      await _photoService.saveLocalAvatar(user.id, avatarUrl.trim());
    }
    _currentUser = user.copyWith(name: name, matricula: matricula, campus: campus, campusId: campusId, avatarUrl: avatarUrl);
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
  Future<String> confirmPasswordReset({required String email, required String code, required String newPassword}) async =>
      'Senha redefinida com sucesso.';

  @override
  Future<List<CampusModel>> fetchCampuses() async => _defaultCampuses;
}
