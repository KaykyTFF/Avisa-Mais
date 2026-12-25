import '../../../data/models/issue_model.dart';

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

/// Gerencia o estado e a aplicação de filtros/ordenação do feed de ocorrências.
class IssueFeedFilterController {
  FeedStatusFilter _status = FeedStatusFilter.all;
  String? _sector;
  FeedSortOrder _sortOrder = FeedSortOrder.recent;

  FeedStatusFilter get status => _status;
  String? get sector => _sector;
  FeedSortOrder get sortOrder => _sortOrder;

  bool get hasActiveFilters =>
      _status != FeedStatusFilter.all ||
      _sector != null ||
      _sortOrder != FeedSortOrder.recent;

  int get activeFilterCount {
    var count = 0;
    if (_status != FeedStatusFilter.all) count++;
    if (_sector != null) count++;
    if (_sortOrder != FeedSortOrder.recent) count++;
    return count;
  }

  bool setStatus(FeedStatusFilter status) {
    if (_status == status) return false;
    _status = status;
    return true;
  }

  bool setSector(String? sector) {
    final normalized =
        (sector == null || sector.trim().isEmpty) ? null : sector.trim();
    if (_sector == normalized) return false;
    _sector = normalized;
    return true;
  }

  bool setSortOrder(FeedSortOrder order) {
    if (_sortOrder == order) return false;
    _sortOrder = order;
    return true;
  }

  bool clear() {
    if (!hasActiveFilters) return false;
    _status = FeedStatusFilter.all;
    _sector = null;
    _sortOrder = FeedSortOrder.recent;
    return true;
  }

  int countByStatus(List<IssueModel> all, FeedStatusFilter filter) {
    return all.where((i) => matchesStatus(i, filter)).length;
  }

  List<String> extractAvailableSectors(List<IssueModel> all) {
    final sectors = <String>{};
    for (final issue in all) {
      final sector = extractSectorName(issue.location);
      if (sector.isNotEmpty) {
        sectors.add(sector);
      }
    }
    final sorted = sectors.toList()..sort();
    return List.unmodifiable(sorted);
  }

  List<IssueModel> apply(List<IssueModel> base) {
    final filtered = base.where((issue) {
      if (!matchesStatus(issue, _status)) return false;
      if (_sector != null && !matchesSector(issue, _sector!)) return false;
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

  bool matchesStatus(IssueModel issue, FeedStatusFilter filter) {
    final normalized = issue.status.trim().toLowerCase();
    return switch (filter) {
      FeedStatusFilter.all => true,
      FeedStatusFilter.pending => normalized == 'pendente',
      FeedStatusFilter.resolved => normalized == 'resolvido',
    };
  }

  bool matchesSector(IssueModel issue, String sector) {
    final normalizedSector = sector.toLowerCase();
    return extractSectorName(issue.location).toLowerCase() ==
            normalizedSector ||
        issue.location.toLowerCase().contains(normalizedSector);
  }

  String extractSectorName(String location) {
    final trimmed = location.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed.split('/');
    for (final part in parts) {
      final segment = part.trim();
      if (segment.toLowerCase().startsWith('setor ')) {
        final name = segment.substring(6).trim();
        if (name.isNotEmpty) return _capitalize(name);
      }
    }

    return _capitalize(parts.first.trim());
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
