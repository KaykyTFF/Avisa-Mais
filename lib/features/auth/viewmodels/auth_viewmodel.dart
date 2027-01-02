import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

/// ViewModel de autenticação e perfil com injeção explícita de [AuthRepository]
/// e estados padronizados (`initial`, `loading`, `success`, `error`).
class AuthViewModel extends SafeChangeNotifier {
  final AuthRepository _repository;
  final Future<void> Function()? _onBeforeSessionClear;
  ViewState<UserModel?> _state;
  List<CampusModel> _campuses = const [];

  AuthViewModel({
    required AuthRepository repository,
    this._onBeforeSessionClear,
  })  : _repository = repository,
        _state = ViewState<UserModel?>.initial(data: repository.currentUser);

  ViewState<UserModel?> get state => _state;
  bool get isLoading => _state.isLoading;
  bool get isLoggedIn => _repository.isLoggedIn;
  UserModel? get currentUser => _repository.currentUser;
  List<CampusModel> get campuses => _campuses;
  AppException? get error => _state.error;
  String? get errorMessage => _state.errorMessage;

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? matricula,
    String? campusId,
  }) =>
      _runGuarded(() async {
        await _repository.register(
          name: name,
          email: email,
          password: password,
          matricula: matricula,
          campusId: campusId,
        );
        return currentUser;
      });

  Future<bool> verifyEmailOtp({required String email, required String code}) =>
      _runGuarded(() => _repository.verifyEmailOtp(email: email, code: code));

  Future<bool> resendEmailOtp(String email) => _runGuarded(() async {
        await _repository.resendEmailOtp(email);
        return currentUser;
      });

  Future<bool> login(String email, String password) =>
      _runGuarded(() => _repository.login(email, password));

  Future<bool> loginAsSector(String identifier, String password) =>
      _runGuarded(() => _repository.loginAsSector(identifier, password));

  Future<bool> logout() => _runGuarded(() async {
        await _onBeforeSessionClear?.call();
        await _repository.logout();
        return null;
      });

  Future<bool> suspendAccount() => _runGuarded(() async {
        await _onBeforeSessionClear?.call();
        await _repository.suspendAccount();
        return null;
      });

  Future<bool> deleteAccount() => _runGuarded(() async {
        await _onBeforeSessionClear?.call();
        await _repository.deleteAccount();
        return null;
      });

  Future<bool> reportUser({required String userId, String reason = ''}) =>
      _runGuarded(() async {
        await _repository.reportUser(userId: userId, reason: reason);
        return currentUser;
      });

  Future<void> enterAsGuest() async {
    await _repository.clearLocalSession();
    _emit(const ViewState<UserModel?>.initial(data: null));
  }

  Future<void> restoreSession() async {
    if (_state.isLoading) return;
    _emit(ViewState<UserModel?>.loading(data: currentUser));
    try {
      final user = await _repository.restoreSession();
      _emit(ViewState<UserModel?>.success(user));
    } catch (error) {
      _emit(ViewState<UserModel?>.error(AppException.fromError(error), data: null));
    }
  }

  Future<void> refreshProfile() async {
    if (!isLoggedIn || _state.isLoading) return;
    try {
      final user = await _repository.fetchCurrentUser();
      _emit(ViewState<UserModel?>.success(user));
    } catch (error) {
      final appError = AppException.fromError(error);
      if (appError.isUnauthorized || appError.isSessionExpired) {
        await handleSessionExpired();
      }
    }
  }

  Future<void> handleSessionExpired() async {
    await _repository.handleSessionExpired();
    _emit(ViewState<UserModel?>.error(AppException.sessionExpired(), data: null));
  }

  Future<bool> updateProfile({
    String? name,
    String? matricula,
    String? campus,
    String? campusId,
    String? avatarUrl,
  }) =>
      _runGuarded(
        () => _repository.updateProfile(
          name: name,
          matricula: matricula,
          campus: campus,
          campusId: campusId,
          avatarUrl: avatarUrl,
        ),
      );

  /// Seleciona a imagem crua da galeria/câmera para pré-ajuste no editor antes de salvar.
  Future<String?> selectProfilePhotoDataUri({required bool fromCamera}) async {
    try {
      return await _repository.selectProfilePhotoDataUri(fromCamera: fromCamera);
    } catch (error) {
      _emit(
        ViewState<UserModel?>.error(AppException.fromError(error), data: currentUser),
      );
      return null;
    }
  }

  /// Retorna `true` quando atualizou, `null` se o usuário cancelou e `false` em erro.
  Future<bool?> pickProfilePhoto({required bool fromCamera}) async {
    if (_state.isLoading) return null;
    _emit(ViewState<UserModel?>.loading(data: currentUser));
    try {
      final updated = await _repository.pickProfilePhoto(fromCamera: fromCamera);
      if (updated == null) {
        _emit(ViewState<UserModel?>.success(currentUser));
        return null;
      }
      _emit(ViewState<UserModel?>.success(updated));
      return true;
    } catch (error) {
      _emit(
        ViewState<UserModel?>.error(AppException.fromError(error), data: currentUser),
      );
      return false;
    }
  }

  Future<bool> removeProfilePhoto() =>
      _runGuarded(_repository.removeProfilePhoto);

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _runGuarded(() async {
        await _repository.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
        return currentUser;
      });

  Future<bool> requestPasswordReset(String email) => _runGuarded(() async {
        await _repository.requestPasswordReset(email);
        return currentUser;
      });

  Future<bool> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _runGuarded(() async {
        await _repository.confirmPasswordReset(
          email: email,
          code: code,
          newPassword: newPassword,
        );
        return currentUser;
      });

  Future<List<CampusModel>> loadCampuses() async {
    try {
      _campuses = await _repository.fetchCampuses();
      safeNotifyListeners();
      return _campuses;
    } catch (_) {
      return _campuses;
    }
  }

  void clearError() {
    if (!_state.hasError) return;
    _emit(ViewState<UserModel?>.initial(data: currentUser));
  }

  Future<bool> _runGuarded(Future<UserModel?> Function() action) async {
    if (_state.isLoading) return false;
    _emit(ViewState<UserModel?>.loading(data: currentUser));
    try {
      final result = await action();
      _emit(ViewState<UserModel?>.success(result));
      return true;
    } catch (error) {
      _emit(
        ViewState<UserModel?>.error(AppException.fromError(error), data: currentUser),
      );
      return false;
    }
  }

  void _emit(ViewState<UserModel?> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }
}
