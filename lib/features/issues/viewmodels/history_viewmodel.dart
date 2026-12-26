import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/issue_history_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/repositories/issue_repository.dart';
import '../widgets/history/history_filters.dart';

/// ViewModel dedicado da tela de Histórico de Demandas (estado independente do feed).
class HistoryViewModel extends SafeChangeNotifier {
  final IssueRepository _repository;
  ViewState<List<IssueModel>> _state;
  IssueHistoryMetricsModel _metrics = IssueHistoryMetricsModel.empty;
  HistoryFilter _filter = HistoryFilter.all;
  HistorySort _sort = HistorySort.recent;
  String _searchQuery = '';
  int _requestToken = 0;

  HistoryViewModel({required IssueRepository repository})
      : _repository = repository,
        _state = ViewState<List<IssueModel>>.initial(
          data: repository.getIssues(),
        );

  ViewState<List<IssueModel>> get state => _state;
  List<IssueModel> get items => _state.data ?? const [];
  IssueHistoryMetricsModel get metrics => _metrics;
  HistoryFilter get filter => _filter;
  HistorySort get sort => _sort;
  String get searchQuery => _searchQuery;
  bool get isLoading => _state.isLoading;
  AppException? get error => _state.error;
  String? get errorMessage => _state.errorMessage;
  bool get requiresLoginForFilter =>
      _filter == HistoryFilter.myIssues && (_state.error?.isUnauthorized ?? false);

  Future<void> loadHistory() async {
    final token = ++_requestToken;
    _emit(ViewState<List<IssueModel>>.loading(data: items));

    try {
      final result = await _repository.fetchIssuesHistory(
        query: _searchQuery,
        status: _statusParamFor(_filter),
        mineOnly: _filter == HistoryFilter.myIssues,
        sort: _sort == HistorySort.mostVoted ? 'most_voted' : 'recent',
      );
      if (isDisposed || token != _requestToken) return;
      _metrics = result.metrics;
      _emit(ViewState<List<IssueModel>>.success(_applySort(result.items)));
    } catch (error) {
      if (isDisposed || token != _requestToken) return;
      final appError = AppException.fromError(error);
      if (_filter == HistoryFilter.myIssues && appError.isUnauthorized) {
        _metrics = IssueHistoryMetricsModel.empty;
        _emit(ViewState<List<IssueModel>>.error(appError, data: const []));
        return;
      }
      _emit(ViewState<List<IssueModel>>.error(appError, data: items));
    }
  }

  Future<void> setFilter(HistoryFilter nextFilter) async {
    if (_filter == nextFilter) return;
    _filter = nextFilter;
    await loadHistory();
  }

  Future<void> setSort(HistorySort nextSort) async {
    if (_sort == nextSort) return;
    _sort = nextSort;
    await loadHistory();
  }

  Future<void> setSearchQuery(String query) async {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    await loadHistory();
  }

  Future<void> resetFilters() async {
    _searchQuery = '';
    _filter = HistoryFilter.all;
    _sort = HistorySort.recent;
    await loadHistory();
  }

  String? _statusParamFor(HistoryFilter filter) {
    return switch (filter) {
      HistoryFilter.resolved => 'RESOLVED',
      HistoryFilter.inProgress => 'IN_PROGRESS',
      HistoryFilter.pending => 'PENDING',
      HistoryFilter.all || HistoryFilter.myIssues => null,
    };
  }

  List<IssueModel> _applySort(List<IssueModel> source) {
    final sorted = List<IssueModel>.of(source);
    switch (_sort) {
      case HistorySort.recent:
        return List.unmodifiable(sorted);
      case HistorySort.oldest:
        final hasDates = sorted.any((i) => i.createdAt != null);
        if (!hasDates) return List.unmodifiable(sorted.reversed);
        sorted.sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return aTime.compareTo(bTime);
        });
        return List.unmodifiable(sorted);
      case HistorySort.mostVoted:
        sorted.sort((a, b) {
          final byUp = b.upvotes.compareTo(a.upvotes);
          return byUp != 0 ? byUp : b.score.compareTo(a.score);
        });
        return List.unmodifiable(sorted);
      case HistorySort.mostDownvoted:
        sorted.sort((a, b) {
          final byDown = b.downvotes.compareTo(a.downvotes);
          return byDown != 0 ? byDown : a.score.compareTo(b.score);
        });
        return List.unmodifiable(sorted);
    }
  }

  void _emit(ViewState<List<IssueModel>> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }
}
