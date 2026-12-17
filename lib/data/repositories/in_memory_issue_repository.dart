import '../../core/errors/app_exception.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../services/issue_photo_service.dart';
import '../services/profile_photo_service.dart';
import 'in_memory_issue_fixtures.dart';
import 'issue_repository.dart';

/// Implementação local em memória de [IssueRepository].
class InMemoryIssueRepository implements IssueRepository {
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};
  final Map<String, List<IssueStatusHistoryModel>> _statusHistory = {};
  final IssuePhotoService _photoService;

  InMemoryIssueRepository({
    bool seedDefaults = true,
    IssuePhotoService? photoService,
  }) : _photoService = photoService ?? InMemoryIssuePhotoService() {
    if (seedDefaults) {
      _issues.addAll(InMemoryIssueFixtures.defaultIssues);
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
      for (final item in _issues) {
        _statusHistory[item.id] = _buildDefaultHistoryFor(item);
      }
    }
  }

  List<IssueStatusHistoryModel> _buildDefaultHistoryFor(IssueModel issue) {
    final created = issue.createdAt ?? DateTime.now().toUtc();
    final entries = <IssueStatusHistoryModel>[
      IssueStatusHistoryModel(
        id: 'hist_${issue.id}_1',
        toStatus: 'PENDING',
        toStatusLabel: 'Pendente',
        changedById: issue.authorId ?? 'usr_01',
        changedByName: issue.authorName ?? 'Comunidade IFPI',
        note: 'Ocorrência criada.',
        createdAt: created,
      ),
    ];
    if (issue.status.toLowerCase().startsWith('resolv')) {
      entries.add(
        IssueStatusHistoryModel(
          id: 'hist_${issue.id}_2',
          fromStatus: 'PENDING',
          fromStatusLabel: 'Pendente',
          toStatus: 'RESOLVED',
          toStatusLabel: 'Resolvido',
          changedById: 'staff_01',
          changedByName: 'Equipe de Manutenção IFPI',
          note: 'Demanda concluída e verificada.',
          createdAt: created.add(const Duration(hours: 2)),
        ),
      );
    }
    return entries;
  }

  @override
  List<IssueModel> getIssues({String query = ''}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.unmodifiable(_issues);
    return List.unmodifiable(
      _issues.where(
        (item) =>
            item.title.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q) ||
            item.status.toLowerCase().contains(q),
      ),
    );
  }

  @override
  Future<List<IssueModel>> fetchIssues({String query = ''}) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      return getIssues(query: query);
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  Future<IssueHistoryPageModel> fetchIssuesHistory({
    String query = '',
    String? status,
    bool mineOnly = false,
    String sort = 'recent',
    int page = 1,
    int limit = 50,
  }) async {
    final scoped = mineOnly
        ? _issues.where((i) => i.userUpvoted || i.authorId != null).toList()
        : List<IssueModel>.of(_issues);
    final metrics = IssueHistoryMetricsModel(
      total: scoped.length,
      resolved: scoped.where((i) => _matchesStatus(i, 'RESOLVED')).length,
      inProgress: scoped.where((i) => _matchesStatus(i, 'IN_PROGRESS')).length,
      pending: scoped.where((i) => _matchesStatus(i, 'PENDING')).length,
      totalUpvotes: scoped.fold<int>(0, (sum, i) => sum + i.upvotes),
    );
    final q = query.trim().toLowerCase();
    final filtered = scoped.where((item) {
      final okStatus = status == null || _matchesStatus(item, status);
      final okQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          (item.description?.toLowerCase().contains(q) ?? false);
      return okStatus && okQuery;
    }).toList();
    if (sort == 'most_voted') {
      filtered.sort((a, b) => b.score.compareTo(a.score));
    } else {
      filtered.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
    }
    return IssueHistoryPageModel(
      metrics: metrics,
      items: List.unmodifiable(filtered),
      page: page,
      limit: limit,
      total: filtered.length,
      totalPages: 1,
    );
  }

  bool _matchesStatus(IssueModel item, String canonical) {
    final code = item.statusCode?.toUpperCase();
    if (code != null) return code == canonical;
    final lower = item.status.toLowerCase();
    return switch (canonical) {
      'RESOLVED' => lower.startsWith('resolv'),
      'IN_PROGRESS' => lower.contains('andamento'),
      'PENDING' => lower.startsWith('pend'),
      _ => false,
    };
  }

  @override
  IssueModel? getIssueById(String id) {
    for (final issue in _issues) {
      if (issue.id == id) return issue;
    }
    return null;
  }

  @override
  Future<IssueModel?> fetchIssueById(String id) async => getIssueById(id);

  @override
  Future<List<IssueStatusHistoryModel>> fetchIssueStatusHistory(
    String issueId,
  ) async =>
      List.unmodifiable(_statusHistory[issueId] ?? const []);

  @override
  void addIssue(IssueModel issue) {
    _issues.insert(0, issue);
    _statusHistory.putIfAbsent(issue.id, () => _buildDefaultHistoryFor(issue));
  }

  @override
  void replaceIssue(IssueModel issue) {
    final i = _issues.indexWhere((e) => e.id == issue.id);
    if (i >= 0) _issues[i] = issue;
  }

  @override
  Future<IssueModel> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 3) {
      throw AppException.validation(
        details: const ['O título deve ter pelo menos 3 caracteres.'],
      );
    }
    final cleanDesc = description?.trim() ?? '';
    final created = IssueModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: trimmedTitle,
      location: (locationLabel ?? '').trim().isNotEmpty
          ? locationLabel!.trim()
          : 'Campus IFPI',
      status: 'Pendente',
      statusCode: 'PENDING',
      campusId: campusId,
      sectorId: sectorId,
      authorId: 'usr_01',
      authorName: 'Aluno IFPI',
      description: cleanDesc.isNotEmpty ? cleanDesc : null,
      imageUrl: imageUrl,
      upvotes: 0,
      downvotes: 0,
      createdAt: DateTime.now().toUtc(),
    );
    addIssue(created);
    return created;
  }

  @override
  Future<List<CampusModel>> fetchCampuses() async =>
      InMemoryIssueFixtures.defaultCampuses;

  @override
  Future<List<SectorModel>> fetchSectors(String campusId) async {
    const names = InMemoryIssueFixtures.defaultSectorNames;
    return List<SectorModel>.generate(
      names.length,
      (i) => SectorModel(id: '${campusId}_s${i + 1}', campusId: campusId, name: names[i]),
      growable: false,
    );
  }

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) => _photoService.pickIssuePhotoDataUri(
        fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery,
      );

  @override
  void toggleUpvote(String id) => _applyVote(id, upvote: true);

  @override
  void toggleDownvote(String id) => _applyVote(id, upvote: false);

  void _applyVote(String id, {required bool upvote}) {
    final i = _issues.indexWhere((e) => e.id == id);
    if (i == -1) return;
    final item = _issues[i];
    _issues[i] = upvote
        ? (item.userUpvoted
            ? item.copyWith(upvotes: item.upvotes - 1, userUpvoted: false)
            : item.copyWith(
                upvotes: item.upvotes + 1,
                userUpvoted: true,
                downvotes: item.userDownvoted ? item.downvotes - 1 : item.downvotes,
                userDownvoted: false,
              ))
        : (item.userDownvoted
            ? item.copyWith(downvotes: item.downvotes - 1, userDownvoted: false)
            : item.copyWith(
                downvotes: item.downvotes + 1,
                userDownvoted: true,
                upvotes: item.userUpvoted ? item.upvotes - 1 : item.upvotes,
                userUpvoted: false,
              ));
  }

  @override
  List<CommentModel> getComments(String issueId) =>
      List.unmodifiable(_comments[issueId] ?? const <CommentModel>[]);

  @override
  void addComment(String issueId, CommentModel comment) {
    _comments.putIfAbsent(issueId, () => []).add(comment);
  }

  @override
  int get totalCount => _issues.length;
}
