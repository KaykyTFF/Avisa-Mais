import 'dart:async';

import '../../core/errors/app_exception.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../models/user_model.dart';
import '../services/issue_photo_service.dart';
import '../services/local_data_store_service.dart';
import '../services/profile_photo_service.dart';
import 'in_memory_issue_fixtures.dart';
import 'in_memory_sector_store.dart';
import 'issue_repository.dart';
import 'issue_vote_toggle_helper.dart';

/// Implementação local em memória + persistência opcional de [IssueRepository].
class InMemoryIssueRepository implements IssueRepository {
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};
  final Map<String, List<IssueStatusHistoryModel>> _statusHistory = {};
  final LocalDataStoreService _store;
  final InMemorySectorStore _sectorStore;
  final IssuePhotoService _photoService;
  final UserModel? Function()? currentUserProvider;
  final void Function(IssueModel)? onIssueCreated;
  final void Function(IssueModel)? onIssueUpvoted;
  final void Function(IssueModel)? onIssueDeleted;
  bool _hydrated = false;
  int _deletedCount = 0;

  InMemoryIssueRepository({
    bool seedDefaults = true,
    IssuePhotoService? photoService,
    LocalDataStoreService? localStore,
    this.currentUserProvider,
    this.onIssueCreated,
    this.onIssueUpvoted,
    this.onIssueDeleted,
  })  : _store = localStore ?? InMemoryLocalDataStoreService(),
        _sectorStore = InMemorySectorStore(localStore: localStore),
        _photoService = photoService ?? InMemoryIssuePhotoService() {
    if (seedDefaults) {
      _issues.addAll(InMemoryIssueFixtures.defaultIssues);
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
      for (final item in _issues) {
        _statusHistory[item.id] = InMemoryIssueFixtures.buildDefaultHistoryFor(item);
      }
    }
  }

  Future<void> _hydrate() async {
    if (_hydrated) return;
    _hydrated = true;
    _deletedCount = await _store.readDeletedIssuesCount();
    final persisted = await _store.readIssues();
    if (persisted == null) return;
    _issues..clear()..addAll(persisted);
    for (final item in _issues) {
      _statusHistory.putIfAbsent(item.id, () => InMemoryIssueFixtures.buildDefaultHistoryFor(item));
    }
  }

  void _persist() => unawaited(_store.saveIssues(_issues));

  @override
  List<IssueModel> getIssues({String query = ''}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.unmodifiable(_issues);
    return List.unmodifiable(_issues.where((i) =>
        i.title.toLowerCase().contains(q) || i.location.toLowerCase().contains(q) || i.status.toLowerCase().contains(q)));
  }

  @override
  Future<List<IssueModel>> fetchIssues({String query = ''}) async {
    await _hydrate();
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
    await _hydrate();
    return InMemoryIssueFixtures.buildHistoryPage(
      allIssues: _issues,
      currentUserId: currentUserProvider?.call()?.id,
      query: query,
      status: status,
      mineOnly: mineOnly,
      sort: sort,
      page: page,
      limit: limit,
    );
  }

  @override
  IssueModel? getIssueById(String id) => _issues.where((e) => e.id == id).firstOrNull;

  @override
  Future<IssueModel?> fetchIssueById(String id) async {
    await _hydrate();
    return getIssueById(id);
  }

  @override
  Future<List<IssueStatusHistoryModel>> fetchIssueStatusHistory(String issueId) async =>
      List.unmodifiable(_statusHistory[issueId] ?? const []);

  @override
  void addIssue(IssueModel issue) {
    _issues.insert(0, issue);
    _statusHistory.putIfAbsent(issue.id, () => InMemoryIssueFixtures.buildDefaultHistoryFor(issue));
    _persist();
  }

  @override
  void replaceIssue(IssueModel issue) {
    final i = _issues.indexWhere((e) => e.id == issue.id);
    if (i < 0) return;
    _issues[i] = issue;
    _persist();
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
    await _hydrate();
    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 3) {
      throw AppException.validation(details: const ['O título deve ter pelo menos 3 caracteres.']);
    }
    final author = currentUserProvider?.call();
    if (author?.role.toUpperCase() == 'STAFF') {
      throw const AppException(statusCode: 403, code: 'SECTOR_CANNOT_CREATE_ISSUE', message: 'Responsáveis de setor não podem criar ocorrências.');
    }
    final authorId = author?.id ?? 'usr_01';
    final authorName = (author?.name.trim().isNotEmpty ?? false) ? author!.name.trim() : 'Aluno IFPI';
    if (!(author?.isSectorManager ?? false)) {
      final activeCount = _issues
          .where((i) => i.authorId == authorId && i.statusCode != 'RESOLVED' && !i.status.toLowerCase().startsWith('resolv'))
          .length;
      if (activeCount >= UserModel.maxActiveIssues) {
        throw const AppException(statusCode: 409, code: 'ACTIVE_ISSUES_LIMIT_REACHED', message: 'Active issues limit reached.');
      }
    }
    final cleanDesc = description?.trim() ?? '';
    final photos = <String>[
      ...imageUrls.map((e) => e.trim()).where((e) => e.isNotEmpty),
      if (imageUrl != null && imageUrl.trim().isNotEmpty && !imageUrls.contains(imageUrl.trim())) imageUrl.trim(),
    ].take(IssueModel.maxPhotos).toList(growable: false);
    final created = IssueModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: trimmedTitle,
      location: (locationLabel ?? '').trim().isNotEmpty ? locationLabel!.trim() : 'Campus IFPI',
      status: 'Pendente', statusCode: 'PENDING', campusId: campusId, sectorId: sectorId,
      authorId: authorId, authorName: authorName,
      description: cleanDesc.isNotEmpty ? cleanDesc : null,
      imageUrl: photos.firstOrNull, imageUrls: photos,
      upvotes: 0, downvotes: 0, createdAt: DateTime.now().toUtc(),
    );
    addIssue(created);
    onIssueCreated?.call(created);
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
    final cur = _issues[i];
    final updated = cur.copyWith(
      title: trimmedTitle ?? cur.title,
      description: description != null ? description.trim() : cur.description,
      campusId: campusId ?? cur.campusId,
      sectorId: sectorId ?? cur.sectorId,
      location: (locationLabel ?? '').trim().isNotEmpty ? locationLabel!.trim() : cur.location,
    );
    _issues[i] = updated;
    _persist();
    return updated;
  }

  @override
  Future<void> deleteIssue(String id) async {
    final idx = _issues.indexWhere((e) => e.id == id);
    if (idx == -1) throw AppException.notFound();
    final removed = _issues.removeAt(idx);
    _comments.remove(id);
    _statusHistory.remove(id);
    _deletedCount++;
    unawaited(_store.saveDeletedIssuesCount(_deletedCount));
    _persist();
    onIssueDeleted?.call(removed);
  }

  @override
  Future<List<CampusModel>> fetchCampuses() async => InMemoryIssueFixtures.defaultCampuses;

  @override
  Future<List<SectorModel>> fetchSectors(String campusId) async {
    await _sectorStore.hydrate();
    return _sectorStore.listForCampus(campusId);
  }

  @override
  Future<SectorModel> createSector({required String campusId, required String name}) =>
      _sectorStore.create(campusId: campusId, name: name);

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) =>
      _photoService.pickIssuePhotoDataUri(fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery);

  @override
  Future<List<String>> pickMultipleIssuePhotos({int maxCount = IssueModel.maxPhotos}) =>
      _photoService.pickMultipleIssuePhotosDataUris(maxCount: maxCount);

  @override
  void toggleUpvote(String id) => _applyVote(id, upvote: true);

  @override
  void toggleDownvote(String id) => _applyVote(id, upvote: false);

  void _applyVote(String id, {required bool upvote}) {
    if (currentUserProvider?.call()?.isSectorManager ?? false) return;
    final i = _issues.indexWhere((e) => e.id == id);
    if (i != -1) {
      final updated = applyLocalVoteToggle(_issues[i], upvote: upvote);
      _issues[i] = updated;
      _persist();
      if (upvote && updated.userUpvoted) onIssueUpvoted?.call(updated);
    }
  }

  @override
  List<CommentModel> getComments(String issueId) => List.unmodifiable(_comments[issueId] ?? const <CommentModel>[]);

  @override
  void addComment(String issueId, CommentModel comment) => _comments.putIfAbsent(issueId, () => []).add(comment);

  @override
  int get totalCount => _issues.length;

  @override
  int get deletedCount => _deletedCount;
}
