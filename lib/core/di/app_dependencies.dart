import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/http_auth_repository.dart';
import '../../data/repositories/http_issue_repository.dart';
import '../../data/repositories/issue_repository.dart';
import '../../data/services/api_client_service.dart';
import '../../data/services/issue_photo_service.dart';
import '../../data/services/profile_photo_service.dart';
import '../../data/services/secure_storage_service.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/issues/viewmodels/issue_viewmodel.dart';
import '../config/app_env.dart';

/// Composition Root centralizado do aplicativo Avisa Mais (A+ IFPI).
///
/// Concentra a criação e injeção explícita de Services, Repositories e
/// ViewModels sem introduzir frameworks de DI desnecessários.
class AppDependencies {
  final SecureStorageService secureStorage;
  final ApiClientService? apiClient;
  final AuthRepository authRepository;
  final IssueRepository issueRepository;
  final AuthViewModel authViewModel;
  final IssueViewModel issueViewModel;

  AppDependencies._({
    required this.secureStorage,
    required this.apiClient,
    required this.authRepository,
    required this.issueRepository,
    required this.authViewModel,
    required this.issueViewModel,
  });

  /// Cria um grafo isolado de dependências (ideal para bootstrap e testes).
  factory AppDependencies.create({
    SecureStorageService? secureStorage,
    ApiClientService? apiClient,
    AuthRepository? authRepository,
    IssueRepository? issueRepository,
    ProfilePhotoService? profilePhotoService,
    IssuePhotoService? issuePhotoService,
    bool useRemoteApi = false,
  }) {
    final resolvedStorage = secureStorage ?? FlutterSecureStorageService();
    final resolvedApiClient = useRemoteApi
        ? (apiClient ?? HttpApiClientService(secureStorage: resolvedStorage))
        : apiClient;

    final resolvedAuthRepo = authRepository ??
        (useRemoteApi && resolvedApiClient != null
            ? HttpAuthRepository(
                apiClient: resolvedApiClient,
                secureStorage: resolvedStorage,
                photoService: profilePhotoService,
              )
            : InMemoryAuthRepository(
                secureStorage: resolvedStorage,
                photoService: profilePhotoService,
              ));

    final resolvedIssueRepo = issueRepository ??
        (useRemoteApi && resolvedApiClient != null
            ? HttpIssueRepository(
                apiClient: resolvedApiClient,
                photoService: issuePhotoService,
              )
            : InMemoryIssueRepository(photoService: issuePhotoService));

    return AppDependencies._(
      secureStorage: resolvedStorage,
      apiClient: resolvedApiClient,
      authRepository: resolvedAuthRepo,
      issueRepository: resolvedIssueRepo,
      authViewModel: AuthViewModel(repository: resolvedAuthRepo),
      issueViewModel: IssueViewModel(repository: resolvedIssueRepo),
    );
  }

  static AppDependencies? _instance;

  /// Instância ativa da composição da aplicação.
  static AppDependencies get instance {
    return _instance ??= AppDependencies.create(
      useRemoteApi: AppEnv.useRemoteApi,
    );
  }

  /// Inicializa a composição no bootstrap (`main.dart`) ou em testes.
  static void initialize([AppDependencies? dependencies]) {
    _instance = dependencies ??
        AppDependencies.create(useRemoteApi: AppEnv.useRemoteApi);
  }

  /// Limpa a instância ativa entre testes para evitar vazamento de estado.
  static void resetForTesting() {
    _instance?.authViewModel.dispose();
    _instance?.issueViewModel.dispose();
    _instance?.apiClient?.dispose();
    _instance = null;
  }
}
