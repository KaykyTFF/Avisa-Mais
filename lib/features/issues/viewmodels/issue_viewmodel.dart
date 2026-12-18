import 'dart:async';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/issue_history_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/models/issue_status_change_model.dart';
import '../../../data/models/sector_model.dart';
import '../../../data/repositories/issue_repository.dart';
import '../../../data/repositories/vote_repository.dart';
import 'issue_catalog_loader.dart';
import 'issue_vote_sync.dart';

/// ViewModel de ocorrências com injeção explícita de [IssueRepository]
/// e estados padronizados (`initial`, `loading`, `success`, `error`).
class IssueViewModel extends SafeChangeNotifier {
  final IssueRepository _repository;
  final IssueCatalogLoader _catalog;
  final IssueVoteSyncCoordinator _voteSync;
  String _searchQuery = '';
  ViewState<List<IssueModel>> _state;

  bool _isSubmitting = false;
  bool _isLoadingDetail = false;
  bool _isDeleting = false;
  AppException? _actionError;
  final Map<String, List<IssueStatusHistoryModel>> _statusHistoryByIssue = {};

  IssueViewModel({
    required IssueRepository repository,
    VoteRepository? voteRepository,
  })  : _repository = repository,
        _catalog = IssueCatalogLoader(repository: repository),
        _voteSync = IssueVoteSyncCoordinator(
          repository: repository,
          voteRepository: voteRepository,
        ),
        _state = ViewState<List<IssueModel>>.initial(
          data: repository.getIssues(),
        );

  ViewState<List<IssueModel>> get state => _state;
  String get searchQuery => _searchQuery;
  bool get isLoading => _state.isLoading;
  bool get isLoadingCatalog => _catalog.isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isDeleting => _isDeleting;
  bool isVoting(String id) => _voteSync.isVoting(id);
  AppException? get error => _actionError ?? _state.error;
  String? get errorMessage => error?.userMessage;
  int get totalCount => _repository.totalCount;

  List<CampusModel> get campuses => _catalog.campuses;
  List<SectorModel> get sectors => _catalog.sectors;
  String? get selectedCampusId => _catalog.selectedCampusId;

  List<IssueModel> get issues => _repository.getIssues(query: _searchQuery);

  IssueModel? getIssue(String id) => _repository.getIssueById(id);

  List<CommentModel> getComments(String issueId) =>
      _repository.getComments(issueId);

  List<IssueStatusHistoryModel> getStatusHistory(String issueId) =>
      List.unmodifiable(_statusHistoryByIssue[issueId] ?? const []);

  void search(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void addIssue(IssueModel issue) {
    _repository.addIssue(issue);
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void applyStatusChange(IssueStatusChangeResultModel result) {
    _repository.replaceIssue(result.issue);
    final list = List<IssueStatusHistoryModel>.of(
      _statusHistoryByIssue[result.issue.id] ?? const [],
    )..add(result.historyEntry);
    _statusHistoryByIssue[result.issue.id] = list;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  Future<void> loadCampusesAndSectors({String? preferredCampusId}) =>
      _catalog.loadAll(
        preferredCampusId: preferredCampusId,
        onNotify: safeNotifyListeners,
        onError: (error) => _actionError = error,
      );

  Future<void> loadSectorsForCampus(String campusId) => _catalog.loadSectors(
        campusId: campusId,
        onNotify: safeNotifyListeners,
        onError: (error) => _actionError = error,
      );

  Future<String?> pickIssuePhoto({required bool fromCamera}) async {
    _actionError = null;
    try {
      return await _repository.pickIssuePhoto(fromCamera: fromCamera);
    } catch (error) {
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return null;
    }
  }

  Future<IssueModel?> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      final created = await _repository.createIssue(
        title: title,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
        description: description,
        imageUrl: imageUrl,
      );
      _isSubmitting = false;
      _emit(ViewState<List<IssueModel>>.success(issues));
      return created;
    } catch (error) {
      _isSubmitting = false;
      final appError = AppException.fromError(error);
      _actionError = appError;
      _emit(ViewState<List<IssueModel>>.error(appError, data: issues));
      return null;
    }
  }

  Future<IssueModel?> loadIssueDetail(String issueId) async {
    if (_isLoadingDetail) return getIssue(issueId);
    _isLoadingDetail = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      final detail = await _repository.fetchIssueById(issueId);
      final history = await _repository.fetchIssueStatusHistory(issueId);
      _statusHistoryByIssue[issueId] = history;
      _isLoadingDetail = false;
      _emit(ViewState<List<IssueModel>>.success(issues));
      return detail;
    } catch (error) {
      _isLoadingDetail = false;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return getIssue(issueId);
    }
  }

  Future<IssueModel?> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      final updated = await _repository.updateIssue(
        id: id,
        title: title,
        description: description,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
      );
      _isSubmitting = false;
      _emit(ViewState<List<IssueModel>>.success(issues));
      return updated;
    } catch (error) {
      _isSubmitting = false;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return null;
    }
  }

  Future<bool> deleteIssue(String id) async {
    if (_isDeleting) return false;
    _isDeleting = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      await _repository.deleteIssue(id);
      _statusHistoryByIssue.remove(id);
      _isDeleting = false;
      _emit(ViewState<List<IssueModel>>.success(issues));
      return true;
    } catch (error) {
      _isDeleting = false;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return false;
    }
  }

  void toggleUpvote(String id) => unawaited(submitUpvote(id));

  void toggleDownvote(String id) => unawaited(submitDownvote(id));

  Future<bool> submitUpvote(String id) => _syncVote(id, isUpvote: true);

  Future<bool> submitDownvote(String id) => _syncVote(id, isUpvote: false);

  Future<bool> _syncVote(String id, {required bool isUpvote}) =>
      _voteSync.syncVote(
        id: id,
        isUpvote: isUpvote,
        onStateChanged: () => _emit(ViewState<List<IssueModel>>.success(issues)),
        onErrorChanged: (error) => _actionError = error,
      );

  void addComment(
    String issueId,
    String content, {
    String userName = 'Kayky Rocha',
    String userRole = 'Aluno',
  }) {
    if (content.trim().isEmpty) return;

    final comment = CommentModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userName: userName,
      userRole: userRole,
      content: content.trim(),
      createdAt: DateTime.now(),
    );

    _repository.addComment(issueId, comment);
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  Future<void> refresh() async {
    if (_state.isLoading) return;

    _actionError = null;
    _emit(ViewState<List<IssueModel>>.loading(data: issues));
    try {
      final fetched = await _repository.fetchIssues(query: _searchQuery);
      _emit(ViewState<List<IssueModel>>.success(fetched));
    } catch (error) {
      final appError = AppException.fromError(error);
      _emit(ViewState<List<IssueModel>>.error(appError, data: issues));
    }
  }

  void clearError() {
    _actionError = null;
    if (!_state.hasError) {
      safeNotifyListeners();
      return;
    }
    _emit(ViewState<List<IssueModel>>.initial(data: issues));
  }

  void _emit(ViewState<List<IssueModel>> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }
}
