import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../services/api_client_service.dart';
import '../services/issue_photo_service.dart';
import '../services/media_upload_service.dart';
import '../services/profile_photo_service.dart';
import 'issue_repository.dart';
import 'issue_vote_toggle_helper.dart';

/// Implementação HTTP real de [IssueRepository] integrada à `avisa-mais-api`.
class HttpIssueRepository implements IssueRepository {
  final ApiClientService _http;
  final IssuePhotoService _photoService;
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};
  int _deletedCount = 0;

  HttpIssueRepository({
    required ApiClientService apiClient,
    IssuePhotoService? photoService,
  })  : _http = apiClient,
        _photoService = photoService ?? DeviceIssuePhotoService();

  @override
  List<IssueModel> getIssues({String query = ''}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.unmodifiable(_issues);
    return List.unmodifiable(
      _issues.where((i) =>
          i.title.toLowerCase().contains(q) ||
          i.location.toLowerCase().contains(q) ||
          i.status.toLowerCase().contains(q)),
    );
  }

  @override
  Future<List<IssueModel>> fetchIssues({String query = ''}) => _guard(() async {
        final trimmed = query.trim();
        final res = await _http.getJson(
          ApiEndpoints.issues,
          queryParameters: {'page': '1', 'limit': '50', if (trimmed.isNotEmpty) 'search': trimmed},
        );
        final raw = res['data'];
        if (raw is! List<dynamic>) throw const FormatException('Missing data list in issues response.');
        final parsed = raw.whereType<Map<String, dynamic>>().map((j) => _hydrateLocalPhoto(IssueModel.fromJson(j))).toList(growable: false);
        if (trimmed.isEmpty) _issues..clear()..addAll(parsed);
        return List.unmodifiable(parsed);
      });

  @override
  Future<IssueHistoryPageModel> fetchIssuesHistory({
    String query = '',
    String? status,
    bool mineOnly = false,
    String sort = 'recent',
    int page = 1,
    int limit = 50,
  }) =>
      _guard(() async {
        final trimmed = query.trim();
        final res = await _http.getJson(
          ApiEndpoints.issuesHistory,
          queryParameters: {
            'page': '$page',
            'limit': '$limit',
            'sort': sort,
            if (mineOnly) 'mine': 'true',
            if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
            if (trimmed.isNotEmpty) 'search': trimmed,
          },
          authenticated: mineOnly,
        );
        final parsed = IssueHistoryPageModel.fromJson(res);
        final hydrated = parsed.items.map(_hydrateLocalPhoto).toList(growable: false);
        hydrated.forEach(_upsertIssue);
        return IssueHistoryPageModel(
          metrics: parsed.metrics, items: List.unmodifiable(hydrated),
          page: parsed.page, limit: parsed.limit, total: parsed.total, totalPages: parsed.totalPages,
        );
      });

  @override
  IssueModel? getIssueById(String id) => _issues.where((e) => e.id == id).firstOrNull;

  @override
  Future<IssueModel?> fetchIssueById(String id) => _guard(() async {
        final res = await _http.getJson(ApiEndpoints.issueById(id));
        final parsed = _hydrateLocalPhoto(IssueModel.fromJson(res));
        _upsertIssue(parsed);
        return parsed;
      });

  @override
  Future<List<IssueStatusHistoryModel>> fetchIssueStatusHistory(String issueId) => _guard(() async {
        final res = await _http.getJson(ApiEndpoints.issueHistory(issueId));
        final entries = res['entries'];
        if (entries is! List<dynamic>) throw const FormatException('Missing entries in issue history.');
        return entries.whereType<Map<String, dynamic>>().map(IssueStatusHistoryModel.fromJson).toList(growable: false);
      });

  @override
  void addIssue(IssueModel issue) => _upsertIssue(issue, insertAtTop: true);

  @override
  void replaceIssue(IssueModel issue) => _upsertIssue(issue);

  Future<List<String>> _uploadOrFallback(List<String> candidates) async {
    try {
      return await MediaUploadService.uploadImageBatch(
        apiClient: _http,
        endpoint: ApiEndpoints.uploadIssueImage,
        candidates: candidates,
        maxCount: IssueModel.maxPhotos,
      );
    } on AppException catch (err) {
      if (err.statusCode == 404 || err.statusCode == 500 || err.statusCode == 503) {
        return candidates.map((e) => e.trim()).where((e) => e.isNotEmpty).take(IssueModel.maxPhotos).toList(growable: false);
      }
      rethrow;
    }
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
  }) =>
      _guard(() async {
        final uploadedUrls = await _uploadOrFallback(imageUrls.isNotEmpty ? imageUrls : [?imageUrl]);
        final res = await _http.postJson(
          ApiEndpoints.issues,
          body: {
            'title': title.trim(),
            'campusId': campusId.trim(),
            'sectorId': sectorId.trim(),
            'description': (description ?? '').trim(),
            'imageUrl': ?uploadedUrls.firstOrNull,
          },
          authenticated: true,
        );
        var created = IssueModel.fromJson(res);
        if (uploadedUrls.isNotEmpty) {
          _photoService.saveLocalPhotos(created.id, uploadedUrls);
          created = created.copyWith(imageUrl: uploadedUrls.first, imageUrls: uploadedUrls);
        }
        created = _hydrateLocalPhoto(created);
        _upsertIssue(created, insertAtTop: true);
        return created;
      });

  @override
  Future<IssueModel> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
  }) =>
      _guard(() async {
        final res = await _http.patchJson(
          ApiEndpoints.issueById(id),
          body: <String, dynamic>{
            if (title != null) 'title': title.trim(),
            if (description != null) 'description': description.trim(),
            if (campusId != null) 'campusId': campusId.trim(),
            if (sectorId != null) 'sectorId': sectorId.trim(),
          },
          authenticated: true,
        );
        final updated = _hydrateLocalPhoto(IssueModel.fromJson(res));
        _upsertIssue(updated);
        return updated;
      });

  @override
  Future<void> deleteIssue(String id) => _guard(() async {
        await _http.deleteVoid(ApiEndpoints.issueById(id), authenticated: true);
        _issues.removeWhere((e) => e.id == id);
        _comments.remove(id);
        _deletedCount++;
      });

  @override
  Future<List<CampusModel>> fetchCampuses() => _fetchPagedList(ApiEndpoints.campuses, CampusModel.fromJson);

  @override
  Future<List<SectorModel>> fetchSectors(String campusId) =>
      _fetchPagedList(ApiEndpoints.campusSectors(campusId), SectorModel.fromJson);

  @override
  Future<SectorModel> createSector({required String campusId, required String name}) => _guard(() async {
        final res = await _http.postJson(
          ApiEndpoints.campusSectors(campusId),
          body: {'name': name.trim()},
          authenticated: true,
        );
        return SectorModel.fromJson(res);
      });

  Future<List<T>> _fetchPagedList<T>(String endpoint, T Function(Map<String, dynamic>) fromJson) =>
      _guard(() async {
        final res = await _http.getJson(endpoint, queryParameters: const {'page': '1', 'limit': '100'});
        final raw = res['data'];
        if (raw is! List<dynamic>) return <T>[];
        return raw.whereType<Map<String, dynamic>>().map(fromJson).toList(growable: false);
      });

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) =>
      _guard(() => _photoService.pickIssuePhotoDataUri(fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery));

  @override
  Future<List<String>> pickMultipleIssuePhotos({int maxCount = IssueModel.maxPhotos}) =>
      _guard(() => _photoService.pickMultipleIssuePhotosDataUris(maxCount: maxCount));

  @override
  void toggleUpvote(String id) => _updateVote(id, upvote: true);

  @override
  void toggleDownvote(String id) => _updateVote(id, upvote: false);

  void _updateVote(String id, {required bool upvote}) {
    final i = _issues.indexWhere((e) => e.id == id);
    if (i != -1) _issues[i] = applyLocalVoteToggle(_issues[i], upvote: upvote);
  }

  @override
  List<CommentModel> getComments(String issueId) =>
      List.unmodifiable(_comments[issueId] ?? const <CommentModel>[]);

  @override
  void addComment(String issueId, CommentModel comment) =>
      _comments.putIfAbsent(issueId, () => []).add(comment);

  @override
  int get totalCount => _issues.length;

  @override
  int get deletedCount => _deletedCount;

  IssueModel _hydrateLocalPhoto(IssueModel issue) {
    final localPhotos = _photoService.readLocalPhotos(issue.id);
    if (localPhotos.isEmpty) return issue;
    final merged = issue.galleryImages.length >= localPhotos.length ? issue.galleryImages : localPhotos;
    return issue.copyWith(imageUrl: issue.imageUrl ?? merged.first, imageUrls: merged);
  }

  void _upsertIssue(IssueModel issue, {bool insertAtTop = false}) {
    final idx = _issues.indexWhere((e) => e.id == issue.id);
    if (idx >= 0) {
      _issues[idx] = issue;
    } else if (insertAtTop) {
      _issues.insert(0, issue);
    } else {
      _issues.add(issue);
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
