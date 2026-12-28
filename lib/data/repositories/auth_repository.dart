import '../models/campus_model.dart';
import '../models/user_model.dart';

export 'in_memory_auth_repository.dart';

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
  Future<UserModel> loginAsSector(String identifier, String password);
  Future<void> logout();
  Future<void> suspendAccount();
  Future<void> deleteAccount();
  Future<void> reportUser({required String userId, String reason = ''});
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
