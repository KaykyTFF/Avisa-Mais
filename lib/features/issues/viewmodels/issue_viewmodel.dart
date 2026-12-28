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
import 'issue_feed_filter.dart';
import 'issue_mutation_coordinator.dart';
import 'issue_vote_sync.dart';

export 'issue_feed_filter.dart' show FeedSortOrder, FeedStatusFilter;

/// ViewModel de ocorrências com injeção explícita de [IssueRepository]
/// e estados padronizados (`initial`, `loading`, `success`, `error`).
class IssueViewModel extends SafeChangeNotifier {
  final IssueRepository _repository;
  final IssueCatalogLoader _catalog;
  final IssueVoteSyncCoordinator _voteSync;
  final IssueMutationCoordinator _mutations;
  final IssueFeedFilterController _filters = IssueFeedFilterController();
  String _searchQuery = '';
  ViewState<List<IssueModel>> _state;
  AppException? _actionError;

  IssueViewModel({
    required IssueRepository repository,
    VoteRepository? voteRepository,
  })  : _repository = repository,
        _catalog = IssueCatalogLoader(repository: repository),
        _mutations = IssueMutationCoordinator(repository: repository),
        _voteSync = IssueVoteSyncCoordinator(
          repository: repository,
          voteRepository: voteRepository,
        ),
        _state = ViewState<List<IssueModel>>.initial(
          data: repository.getIssues(),
        );

  ViewState<List<IssueModel>> get state => _state;
  String get searchQuery => _searchQuery;
  FeedStatusFilter get statusFilter => _filters.status;
  String? get sectorFilter => _filters.sector;
  FeedSortOrder get sortOrder => _filters.sortOrder;
  bool get hasActiveFilters => _filters.hasActiveFilters;
  int get activeFilterCount => _filters.activeFilterCount;
  bool get isLoading => _state.isLoading;
  bool get isLoadingCatalog => _catalog.isLoading;
  bool get isSubmitting => _mutations.isSubmitting;
  bool get isLoadingDetail => _mutations.isLoadingDetail;
  bool get isDeleting => _mutations.isDeleting;
  bool isVoting(String id) => _voteSync.isVoting(id);
  AppException? get error => _actionError ?? _state.error;
  String? get errorMessage => error?.userMessage;
  int get totalCount => _repository.totalCount;
  int get deletedCount => _repository.deletedCount;

  List<CampusModel> get campuses => _catalog.campuses;
  List<SectorModel> get sectors => _catalog.sectors;
  String? get selectedCampusId => _catalog.selectedCampusId;
  List<IssueModel> get allIssues => _repository.getIssues();
  int get pendingCount => _filters.countByStatus(allIssues, FeedStatusFilter.pending);
  int get resolvedCount => _filters.countByStatus(allIssues, FeedStatusFilter.resolved);
  List<String> get availableSectors => _filters.extractAvailableSectors(allIssues);
  List<IssueModel> get issues => _filters.apply(_repository.getIssues(query: _searchQuery));

  IssueModel? getIssue(String id) => _repository.getIssueById(id);
  List<CommentModel> getComments(String issueId) => _repository.getComments(issueId);
  List<IssueStatusHistoryModel> getStatusHistory(String issueId) =>
      _mutations.getStatusHistory(issueId);

  void search(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _emitSuccess();
  }

  void setStatusFilter(FeedStatusFilter status) {
    if (_filters.setStatus(status)) _emitSuccess();
  }

  void setSectorFilter(String? sector) {
    if (_filters.setSector(sector)) _emitSuccess();
  }

  void setSortOrder(FeedSortOrder order) {
    if (_filters.setSortOrder(order)) _emitSuccess();
  }

  void clearFilters() {
    if (_filters.clear()) _emitSuccess();
  }

  void addIssue(IssueModel issue) {
    _repository.addIssue(issue);
    _emitSuccess();
  }

  void applyStatusChange(IssueStatusChangeResultModel result) {
    _mutations.applyStatusChange(result);
    _emitSuccess();
  }

  Future<void> loadCampusesAndSectors({String? preferredCampusId}) => _catalog.loadAll(
        preferredCampusId: preferredCampusId,
        onNotify: safeNotifyListeners,
        onError: (error) => _actionError = error,
      );

  Future<void> loadSectorsForCampus(String campusId) => _catalog.loadSectors(
        campusId: campusId,
        onNotify: safeNotifyListeners,
        onError: (error) => _actionError = error,
      );

  Future<SectorModel?> createSector({
    required String campusId,
    required String name,
  }) =>
      _catalog.createSector(
        campusId: campusId,
        name: name,
        onNotify: safeNotifyListeners,
        onError: (error) => _actionError = error,
      );

  Future<String?> pickIssuePhoto({required bool fromCamera}) =>
      _mutations.pickIssuePhoto(
        fromCamera: fromCamera,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
      );

  Future<List<String>> pickMultipleIssuePhotos({
    int maxCount = IssueModel.maxPhotos,
  }) =>
      _mutations.pickMultipleIssuePhotos(
        maxCount: maxCount,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
      );

  Future<IssueModel?> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
    List<String> imageUrls = const [],
  }) =>
      _mutations.createIssue(
        title: title,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
        description: description,
        imageUrl: imageUrl,
        imageUrls: imageUrls,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
        onSuccess: _emitSuccess,
        onErrorState: (err) => _emit(ViewState<List<IssueModel>>.error(err, data: issues)),
      );

  Future<IssueModel?> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
  }) =>
      _mutations.updateIssue(
        id: id,
        title: title,
        description: description,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
        onSuccess: _emitSuccess,
      );

  Future<IssueModel?> loadIssueDetail(String issueId) => _mutations.loadIssueDetail(
        issueId,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
        onSuccess: _emitSuccess,
      );

  Future<bool> deleteIssue(String id) => _mutations.deleteIssue(
        id,
        onError: (error) => _actionError = error,
        onNotify: safeNotifyListeners,
        onSuccess: _emitSuccess,
      );

  void toggleUpvote(String id) => unawaited(submitUpvote(id));
  void toggleDownvote(String id) => unawaited(submitDownvote(id));
  Future<bool> submitUpvote(String id) => _syncVote(id, isUpvote: true);
  Future<bool> submitDownvote(String id) => _syncVote(id, isUpvote: false);

  Future<bool> _syncVote(String id, {required bool isUpvote}) => _voteSync.syncVote(
        id: id,
        isUpvote: isUpvote,
        onStateChanged: _emitSuccess,
        onErrorChanged: (error) => _actionError = error,
      );

  void addComment(
    String issueId,
    String content, {
    String userName = 'Kayky Rocha',
    String userRole = 'Aluno',
  }) {
    if (content.trim().isEmpty) return;
    _repository.addComment(
      issueId,
      CommentModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userName: userName,
        userRole: userRole,
        content: content.trim(),
        createdAt: DateTime.now(),
      ),
    );
    _emitSuccess();
  }

  Future<void> refresh() async {
    if (_state.isLoading) return;
    _actionError = null;
    _emit(ViewState<List<IssueModel>>.loading(data: issues));
    try {
      await _repository.fetchIssues(query: _searchQuery);
      _emitSuccess();
    } catch (error) {
      _emit(ViewState<List<IssueModel>>.error(AppException.fromError(error), data: issues));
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

  void _emitSuccess() => _emit(ViewState<List<IssueModel>>.success(issues));

  void _emit(ViewState<List<IssueModel>> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }
}
