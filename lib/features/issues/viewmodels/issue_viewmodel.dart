import 'dart:async';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/issue_history_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/models/sector_model.dart';
import '../../../data/repositories/issue_repository.dart';
import '../../../data/repositories/vote_repository.dart';

/// ViewModel de ocorrências com injeção explícita de [IssueRepository]
/// e estados padronizados (`initial`, `loading`, `success`, `error`).
class IssueViewModel extends SafeChangeNotifier {
  final IssueRepository _repository;
  final VoteRepository? _voteRepository;
  String _searchQuery = '';
  ViewState<List<IssueModel>> _state;

  List<CampusModel> _campuses = const [];
  List<SectorModel> _sectors = const [];
  String? _selectedCampusId;
  bool _isLoadingCatalog = false;
  bool _isSubmitting = false;
  bool _isLoadingDetail = false;
  AppException? _actionError;
  final Set<String> _votingIssueIds = <String>{};
  final Map<String, List<IssueStatusHistoryModel>> _statusHistoryByIssue = {};

  IssueViewModel({
    required IssueRepository repository,
    this._voteRepository,
  })  : _repository = repository,
        _state = ViewState<List<IssueModel>>.initial(
          data: repository.getIssues(),
        );

  ViewState<List<IssueModel>> get state => _state;
  String get searchQuery => _searchQuery;
  bool get isLoading => _state.isLoading;
  bool get isLoadingCatalog => _isLoadingCatalog;
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingDetail => _isLoadingDetail;
  bool isVoting(String id) => _votingIssueIds.contains(id);
  AppException? get error => _actionError ?? _state.error;
  String? get errorMessage => error?.userMessage;
  int get totalCount => _repository.totalCount;

  List<CampusModel> get campuses => _campuses;
  List<SectorModel> get sectors => _sectors;
  String? get selectedCampusId => _selectedCampusId;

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

  Future<void> loadCampusesAndSectors({String? preferredCampusId}) async {
    if (_isLoadingCatalog) return;
    _isLoadingCatalog = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      final fetchedCampuses = await _repository.fetchCampuses();
      _campuses = fetchedCampuses;

      String? targetCampusId = preferredCampusId ?? _selectedCampusId;
      final hasTarget = targetCampusId != null &&
          fetchedCampuses.any((campus) => campus.id == targetCampusId);
      if (!hasTarget) {
        targetCampusId =
            fetchedCampuses.isNotEmpty ? fetchedCampuses.first.id : null;
      }
      _selectedCampusId = targetCampusId;

      _sectors = targetCampusId != null
          ? await _repository.fetchSectors(targetCampusId)
          : const [];
    } catch (error) {
      _actionError = AppException.fromError(error);
    } finally {
      _isLoadingCatalog = false;
      safeNotifyListeners();
    }
  }

  Future<void> loadSectorsForCampus(String campusId) async {
    if (campusId.trim().isEmpty) return;
    _selectedCampusId = campusId;
    _isLoadingCatalog = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      _sectors = await _repository.fetchSectors(campusId);
    } catch (error) {
      _actionError = AppException.fromError(error);
    } finally {
      _isLoadingCatalog = false;
      safeNotifyListeners();
    }
  }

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

  void toggleUpvote(String id) => unawaited(submitUpvote(id));

  void toggleDownvote(String id) => unawaited(submitDownvote(id));

  Future<bool> submitUpvote(String id) => _syncVote(id, isUpvote: true);

  Future<bool> submitDownvote(String id) => _syncVote(id, isUpvote: false);

  Future<bool> _syncVote(String id, {required bool isUpvote}) async {
    if (_votingIssueIds.contains(id)) return false;
    final previous = _repository.getIssueById(id);
    if (previous == null) return false;

    final removing = isUpvote ? previous.userUpvoted : previous.userDownvoted;
    _actionError = null;
    isUpvote ? _repository.toggleUpvote(id) : _repository.toggleDownvote(id);

    final voteRepo = _voteRepository;
    if (voteRepo == null) {
      _emit(ViewState<List<IssueModel>>.success(issues));
      return true;
    }

    _votingIssueIds.add(id);
    _emit(ViewState<List<IssueModel>>.success(issues));
    try {
      final result = removing
          ? await voteRepo.removeVote(id)
          : await voteRepo.castVote(
              id,
              isUpvote ? VoteDirection.up : VoteDirection.down,
            );
      final current = _repository.getIssueById(id) ?? previous;
      _repository.replaceIssue(
        current.copyWith(
          upvotes: result.upvotes,
          downvotes: result.downvotes,
          userUpvoted: result.userUpvoted,
          userDownvoted: result.userDownvoted,
        ),
      );
      _votingIssueIds.remove(id);
      _emit(ViewState<List<IssueModel>>.success(issues));
      return true;
    } catch (error) {
      _votingIssueIds.remove(id);
      _repository.replaceIssue(previous);
      _actionError = AppException.fromError(error);
      _emit(ViewState<List<IssueModel>>.success(issues));
      return false;
    }
  }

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
