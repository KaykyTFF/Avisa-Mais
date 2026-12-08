import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/repositories/issue_repository.dart';

/// Filtro de status para o feed principal de ocorrências.
enum FeedStatusFilter {
  all('Todos'),
  pending('Pendente'),
  resolved('Resolvido');

  final String label;
  const FeedStatusFilter(this.label);
}

/// Ordenação disponível para o feed principal de ocorrências.
enum FeedSortOrder {
  recent('Mais recentes'),
  mostVoted('Mais votadas'),
  leastVoted('Menos votadas');

  final String label;
  const FeedSortOrder(this.label);
}

/// ViewModel de ocorrências com injeção explícita de [IssueRepository]
/// e estados padronizados (`initial`, `loading`, `success`, `error`).
class IssueViewModel extends SafeChangeNotifier {
  final IssueRepository _repository;
  String _searchQuery = '';
  FeedStatusFilter _statusFilter = FeedStatusFilter.all;
  String? _sectorFilter;
  FeedSortOrder _sortOrder = FeedSortOrder.recent;
  ViewState<List<IssueModel>> _state;

  IssueViewModel({required IssueRepository repository})
      : _repository = repository,
        _state = ViewState<List<IssueModel>>.initial(
          data: repository.getIssues(),
        );

  ViewState<List<IssueModel>> get state => _state;
  String get searchQuery => _searchQuery;
  FeedStatusFilter get statusFilter => _statusFilter;
  String? get sectorFilter => _sectorFilter;
  FeedSortOrder get sortOrder => _sortOrder;
  bool get isLoading => _state.isLoading;
  AppException? get error => _state.error;
  String? get errorMessage => _state.errorMessage;
  int get totalCount => _repository.totalCount;

  bool get hasActiveFilters =>
      _statusFilter != FeedStatusFilter.all ||
      _sectorFilter != null ||
      _sortOrder != FeedSortOrder.recent;

  int get activeFilterCount {
    var count = 0;
    if (_statusFilter != FeedStatusFilter.all) count++;
    if (_sectorFilter != null) count++;
    if (_sortOrder != FeedSortOrder.recent) count++;
    return count;
  }

  /// Lista completa sem filtros do feed (usada em visões com filtros próprios).
  List<IssueModel> get allIssues => _repository.getIssues();

  int get pendingCount =>
      allIssues.where((i) => _matchesStatus(i, FeedStatusFilter.pending)).length;

  int get resolvedCount =>
      allIssues.where((i) => _matchesStatus(i, FeedStatusFilter.resolved)).length;

  /// Setores disponíveis extraídos das ocorrências cadastradas.
  List<String> get availableSectors {
    final sectors = <String>{};
    for (final issue in _repository.getIssues()) {
      final sector = _extractSectorName(issue.location);
      if (sector.isNotEmpty) {
        sectors.add(sector);
      }
    }
    final sorted = sectors.toList()..sort();
    return List.unmodifiable(sorted);
  }

  /// Ocorrências filtradas por busca, status, setor e ordenação do feed.
  List<IssueModel> get issues {
    final base = _repository.getIssues(query: _searchQuery);
    final filtered = base.where((issue) {
      if (!_matchesStatus(issue, _statusFilter)) return false;
      if (_sectorFilter != null && !_matchesSector(issue, _sectorFilter!)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case FeedSortOrder.recent:
        break;
      case FeedSortOrder.mostVoted:
        filtered.sort((a, b) => b.score.compareTo(a.score));
      case FeedSortOrder.leastVoted:
        filtered.sort((a, b) => a.score.compareTo(b.score));
    }

    return List.unmodifiable(filtered);
  }

  IssueModel? getIssue(String id) => _repository.getIssueById(id);

  List<CommentModel> getComments(String issueId) =>
      _repository.getComments(issueId);

  void search(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void setStatusFilter(FeedStatusFilter status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void setSectorFilter(String? sector) {
    final normalized = (sector == null || sector.trim().isEmpty)
        ? null
        : sector.trim();
    if (_sectorFilter == normalized) return;
    _sectorFilter = normalized;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void setSortOrder(FeedSortOrder order) {
    if (_sortOrder == order) return;
    _sortOrder = order;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void clearFilters() {
    if (!hasActiveFilters) return;
    _statusFilter = FeedStatusFilter.all;
    _sectorFilter = null;
    _sortOrder = FeedSortOrder.recent;
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void addIssue(IssueModel issue) {
    _repository.addIssue(issue);
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void toggleUpvote(String id) {
    _repository.toggleUpvote(id);
    _emit(ViewState<List<IssueModel>>.success(issues));
  }

  void toggleDownvote(String id) {
    _repository.toggleDownvote(id);
    _emit(ViewState<List<IssueModel>>.success(issues));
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

    _emit(ViewState<List<IssueModel>>.loading(data: issues));
    try {
      await _repository.fetchIssues(query: _searchQuery);
      _emit(ViewState<List<IssueModel>>.success(issues));
    } catch (error) {
      final appError = AppException.fromError(error);
      _emit(ViewState<List<IssueModel>>.error(appError, data: issues));
    }
  }

  void clearError() {
    if (!_state.hasError) return;
    _emit(ViewState<List<IssueModel>>.initial(data: issues));
  }

  void _emit(ViewState<List<IssueModel>> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }

  bool _matchesStatus(IssueModel issue, FeedStatusFilter filter) {
    final normalized = issue.status.trim().toLowerCase();
    return switch (filter) {
      FeedStatusFilter.all => true,
      FeedStatusFilter.pending => normalized == 'pendente',
      FeedStatusFilter.resolved => normalized == 'resolvido',
    };
  }

  bool _matchesSector(IssueModel issue, String sector) {
    final normalizedSector = sector.toLowerCase();
    return _extractSectorName(issue.location).toLowerCase() ==
            normalizedSector ||
        issue.location.toLowerCase().contains(normalizedSector);
  }

  String _extractSectorName(String location) {
    final trimmed = location.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed.split('/');
    for (final part in parts) {
      final segment = part.trim();
      if (segment.toLowerCase().startsWith('setor ')) {
        final name = segment.substring(6).trim();
        if (name.isNotEmpty) {
          return _capitalize(name);
        }
      }
    }

    return _capitalize(parts.first.trim());
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
