import '../../core/errors/app_exception.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../models/user_model.dart';
import '../services/issue_photo_service.dart';
import '../services/profile_photo_service.dart';
import 'in_memory_issue_fixtures.dart';
import 'in_memory_sector_store.dart';
import 'issue_repository.dart';
import 'issue_vote_toggle_helper.dart';

/// Implementação local em memória de [IssueRepository].
class InMemoryIssueRepository implements IssueRepository {
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};
  final Map<String, List<IssueStatusHistoryModel>> _statusHistory = {};
  final InMemorySectorStore _sectorStore = InMemorySectorStore();
  final IssuePhotoService _photoService;
  final UserModel? Function()? currentUserProvider;

  InMemoryIssueRepository({
    bool seedDefaults = true,
    IssuePhotoService? photoService,
    this.currentUserProvider,
  }) : _photoService = photoService ?? InMemoryIssuePhotoService() {
    if (seedDefaults) {
      _issues.addAll(InMemoryIssueFixtures.defaultIssues);
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
      for (final item in _issues) {
        _statusHistory[item.id] = InMemoryIssueFixtures.buildDefaultHistoryFor(item);
      }
    }
  }

  @override
  List<IssueModel> getIssues({String query = ''}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.unmodifiable(_issues);
    return List.unmodifiable(
      _issues.where((item) =>
          item.title.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          item.status.toLowerCase().contains(q)),
    );
  }

  @override
  Future<List<IssueModel>> fetchIssues({String query = ''}) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return getIssues(query: query);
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
    final uid = currentUserProvider?.call()?.id;
    final scoped = mineOnly
        ? _issues.where((i) => i.userUpvoted || (uid != null ? i.authorId == uid : i.authorId != null)).toList()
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
      filtered.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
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
  IssueModel? getIssueById(String id) => _issues.where((e) => e.id == id).firstOrNull;

  @override
  Future<IssueModel?> fetchIssueById(String id) async => getIssueById(id);

  @override
  Future<List<IssueStatusHistoryModel>> fetchIssueStatusHistory(String issueId) async =>
      List.unmodifiable(_statusHistory[issueId] ?? const []);

  @override
  void addIssue(IssueModel issue) {
    _issues.insert(0, issue);
    _statusHistory.putIfAbsent(issue.id, () => InMemoryIssueFixtures.buildDefaultHistoryFor(issue));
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
    List<String> imageUrls = const [],
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 3) {
      throw AppException.validation(details: const ['O título deve ter pelo menos 3 caracteres.']);
    }
    final author = currentUserProvider?.call();
    final authorId = author?.id ?? 'usr_01';
    final authorName = (author?.name.trim().isNotEmpty ?? false) ? author!.name.trim() : 'Aluno IFPI';
    final activeCount = _issues
        .where((i) => i.authorId == authorId && i.statusCode != 'RESOLVED' && !i.status.toLowerCase().startsWith('resolv'))
        .length;
    if (activeCount >= UserModel.maxActiveIssues) {
      throw const AppException(
        statusCode: 409,
        code: 'ACTIVE_ISSUES_LIMIT_REACHED',
        message: 'Active issues limit reached.',
      );
    }
    final cleanDesc = description?.trim() ?? '';
    final photos = <String>[
      ...imageUrls.map((e) => e.trim()).where((e) => e.isNotEmpty),
      if (imageUrl != null && imageUrl.trim().isNotEmpty && !imageUrls.contains(imageUrl.trim()))
        imageUrl.trim(),
    ].take(IssueModel.maxPhotos).toList(growable: false);
    final created = IssueModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: trimmedTitle,
      location: (locationLabel ?? '').trim().isNotEmpty ? locationLabel!.trim() : 'Campus IFPI',
      status: 'Pendente',
      statusCode: 'PENDING',
      campusId: campusId,
      sectorId: sectorId,
      authorId: authorId,
      authorName: authorName,
      description: cleanDesc.isNotEmpty ? cleanDesc : null,
      imageUrl: photos.firstOrNull,
      imageUrls: photos,
      upvotes: 0,
      downvotes: 0,
      createdAt: DateTime.now().toUtc(),
    );
    addIssue(created);
    return created;
  }

  @override
  Future<IssueModel> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
  }) async {
    final i = _issues.indexWhere((e) => e.id == id);
    if (i == -1) throw AppException.notFound();
    final trimmedTitle = title?.trim();
    if (trimmedTitle != null && trimmedTitle.length < 3) {
      throw AppException.validation(details: const ['O título deve ter pelo menos 3 caracteres.']);
    }
    final current = _issues[i];
    final updated = current.copyWith(
      title: trimmedTitle ?? current.title,
      description: description != null ? description.trim() : current.description,
      campusId: campusId ?? current.campusId,
      sectorId: sectorId ?? current.sectorId,
      location: (locationLabel ?? '').trim().isNotEmpty ? locationLabel!.trim() : current.location,
    );
    _issues[i] = updated;
    return updated;
  }

  @override
  Future<void> deleteIssue(String id) async {
    final before = _issues.length;
    _issues.removeWhere((e) => e.id == id);
    if (_issues.length == before) throw AppException.notFound();
    _comments.remove(id);
    _statusHistory.remove(id);
  }

  @override
  Future<List<CampusModel>> fetchCampuses() async =>
      InMemoryIssueFixtures.defaultCampuses;

  @override
  Future<List<SectorModel>> fetchSectors(String campusId) async =>
      _sectorStore.listForCampus(campusId);

  @override
  Future<SectorModel> createSector({
    required String campusId,
    required String name,
  }) async =>
      _sectorStore.create(campusId: campusId, name: name);

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) => _photoService.pickIssuePhotoDataUri(
        fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery,
      );

  @override
  Future<List<String>> pickMultipleIssuePhotos({int maxCount = IssueModel.maxPhotos}) =>
      _photoService.pickMultipleIssuePhotosDataUris(maxCount: maxCount);

  @override
  void toggleUpvote(String id) => _applyVote(id, upvote: true);

  @override
  void toggleDownvote(String id) => _applyVote(id, upvote: false);

  void _applyVote(String id, {required bool upvote}) {
    final i = _issues.indexWhere((e) => e.id == id);
    if (i != -1) _issues[i] = applyLocalVoteToggle(_issues[i], upvote: upvote);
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
