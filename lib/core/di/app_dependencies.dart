import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/comment_repository.dart';
import '../../data/repositories/http_auth_repository.dart';
import '../../data/repositories/http_comment_repository.dart';
import '../../data/repositories/http_issue_repository.dart';
import '../../data/repositories/http_issue_status_repository.dart';
import '../../data/repositories/http_notification_repository.dart';
import '../../data/repositories/http_vote_repository.dart';
import '../../data/repositories/issue_repository.dart';
import '../../data/repositories/issue_status_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/vote_repository.dart';
import '../../data/services/api_client_service.dart';
import '../../data/services/issue_photo_service.dart';
import '../../data/services/local_data_store_service.dart';
import '../../data/services/profile_photo_service.dart';
import '../../data/services/secure_storage_service.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/issues/viewmodels/history_viewmodel.dart';
import '../../features/issues/viewmodels/issue_chat_viewmodel.dart';
import '../../features/issues/viewmodels/issue_status_viewmodel.dart';
import '../../features/issues/viewmodels/issue_viewmodel.dart';
import '../../features/notifications/viewmodels/notifications_viewmodel.dart';
import '../config/app_env.dart';

/// Composition Root centralizado do aplicativo Avisa Mais (A+ IFPI).
///
/// Concentra a criação e injeção explícita de Services, Repositories e
/// ViewModels sem introduzir frameworks de DI desnecessários.
class AppDependencies {
  final SecureStorageService secureStorage;
  final ApiClientService apiClient;
  final AuthRepository authRepository;
  final IssueRepository issueRepository;
  final IssueStatusRepository issueStatusRepository;
  final VoteRepository? voteRepository;
  final CommentRepository commentRepository;
  final NotificationRepository notificationRepository;
  final AuthViewModel authViewModel;
  final IssueViewModel issueViewModel;
  final IssueStatusViewModel issueStatusViewModel;
  final HistoryViewModel historyViewModel;
  final IssueChatViewModel issueChatViewModel;
  final NotificationsViewModel notificationsViewModel;

  AppDependencies._({
    required this.secureStorage,
    required this.apiClient,
    required this.authRepository,
    required this.issueRepository,
    required this.issueStatusRepository,
    required this.voteRepository,
    required this.commentRepository,
    required this.notificationRepository,
    required this.authViewModel,
    required this.issueViewModel,
    required this.issueStatusViewModel,
    required this.historyViewModel,
    required this.issueChatViewModel,
    required this.notificationsViewModel,
  });

  /// Cria um grafo isolado de dependências (ideal para bootstrap e testes).
  factory AppDependencies.create({
    SecureStorageService? secureStorage,
    ApiClientService? apiClient,
    AuthRepository? authRepository,
    IssueRepository? issueRepository,
    IssueStatusRepository? issueStatusRepository,
    VoteRepository? voteRepository,
    CommentRepository? commentRepository,
    NotificationRepository? notificationRepository,
    ProfilePhotoService? profilePhotoService,
    IssuePhotoService? issuePhotoService,
    LocalDataStoreService? localDataStore,
    bool useRemoteApi = true,
    bool seedDefaultDemoData = true,
  }) {
    final resolvedStorage = secureStorage ?? FlutterSecureStorageService();
    final resolvedLocalStore = localDataStore ?? InMemoryLocalDataStoreService();
    final resolvedApiClient =
        apiClient ?? HttpApiClientService(secureStorage: resolvedStorage);

    final resolvedAuthRepo = authRepository ??
        (useRemoteApi
            ? HttpAuthRepository(
                apiClient: resolvedApiClient,
                secureStorage: resolvedStorage,
                photoService: profilePhotoService,
              )
            : InMemoryAuthRepository(
                secureStorage: resolvedStorage,
                photoService: profilePhotoService,
                localStore: resolvedLocalStore,
              ));

    final resolvedIssueRepo = issueRepository ??
        (useRemoteApi
            ? HttpIssueRepository(
                apiClient: resolvedApiClient,
                photoService: issuePhotoService,
              )
            : InMemoryIssueRepository(
                seedDefaults: seedDefaultDemoData,
                photoService: issuePhotoService,
                localStore: resolvedLocalStore,
                currentUserProvider: () => resolvedAuthRepo.currentUser,
              ));

    final resolvedCommentRepo = commentRepository ??
        (useRemoteApi
            ? HttpCommentRepository(apiClient: resolvedApiClient)
            : InMemoryCommentRepository(
                seedDefaults: seedDefaultDemoData,
                localStore: resolvedLocalStore,
                currentUserProvider: () => resolvedAuthRepo.currentUser,
              ));

    final resolvedVoteRepo = voteRepository ??
        (useRemoteApi ? HttpVoteRepository(apiClient: resolvedApiClient) : null);

    final resolvedStatusRepo = issueStatusRepository ??
        (useRemoteApi
            ? HttpIssueStatusRepository(apiClient: resolvedApiClient)
            : InMemoryIssueStatusRepository(
                issueRepository: resolvedIssueRepo,
                currentUserProvider: () => resolvedAuthRepo.currentUser,
              ));

    final resolvedNotificationRepo = notificationRepository ??
        (useRemoteApi
            ? HttpNotificationRepository(apiClient: resolvedApiClient)
            : InMemoryNotificationRepository());

    final issueVm = IssueViewModel(
      repository: resolvedIssueRepo,
      voteRepository: resolvedVoteRepo,
    );
    final historyVm = HistoryViewModel(repository: resolvedIssueRepo);

    return AppDependencies._(
      secureStorage: resolvedStorage,
      apiClient: resolvedApiClient,
      authRepository: resolvedAuthRepo,
      issueRepository: resolvedIssueRepo,
      issueStatusRepository: resolvedStatusRepo,
      voteRepository: resolvedVoteRepo,
      commentRepository: resolvedCommentRepo,
      notificationRepository: resolvedNotificationRepo,
      authViewModel: AuthViewModel(repository: resolvedAuthRepo),
      issueViewModel: issueVm,
      issueStatusViewModel: IssueStatusViewModel(
        repository: resolvedStatusRepo,
        onStatusApplied: (result) {
          issueVm.applyStatusChange(result);
          historyVm.loadHistory();
        },
      ),
      historyViewModel: historyVm,
      issueChatViewModel: IssueChatViewModel(repository: resolvedCommentRepo),
      notificationsViewModel: NotificationsViewModel(
        repository: resolvedNotificationRepo,
      ),
    );
  }

  static AppDependencies? _instance;

  /// Instância ativa da composição da aplicação.
  static AppDependencies get instance {
    return _instance ??= AppDependencies.create(
      useRemoteApi: AppEnv.useRemoteApi,
      seedDefaultDemoData: false,
      profilePhotoService: DeviceProfilePhotoService(),
      issuePhotoService: DeviceIssuePhotoService(),
      localDataStore: DeviceLocalDataStoreService(),
    );
  }

  /// Inicializa a composição no bootstrap (`main.dart`) ou em testes.
  static void initialize([AppDependencies? dependencies]) {
    _instance = dependencies ??
        AppDependencies.create(
          useRemoteApi: AppEnv.useRemoteApi,
          seedDefaultDemoData: false,
          profilePhotoService: DeviceProfilePhotoService(),
          issuePhotoService: DeviceIssuePhotoService(),
          localDataStore: DeviceLocalDataStoreService(),
        );
  }

  /// Limpa a instância ativa entre testes para evitar vazamento de estado.
  static void resetForTesting() {
    _instance?.authViewModel.dispose();
    _instance?.issueViewModel.dispose();
    _instance?.issueStatusViewModel.dispose();
    _instance?.historyViewModel.dispose();
    _instance?.issueChatViewModel.dispose();
    _instance?.notificationsViewModel.dispose();
    _instance?.apiClient.dispose();
    _instance = null;
  }
}
