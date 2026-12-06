import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../services/api_client_service.dart';
import '../services/issue_photo_service.dart';
import '../services/profile_photo_service.dart';
import 'issue_repository.dart';

/// Implementação HTTP real de [IssueRepository] integrada à `avisa-mais-api`.
class HttpIssueRepository implements IssueRepository {
  final ApiClientService _http;
  final IssuePhotoService _photoService;
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};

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
      _issues.where(
        (item) =>
            item.title.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q) ||
            item.status.toLowerCase().contains(q),
      ),
    );
  }

  @override
  Future<List<IssueModel>> fetchIssues({String query = ''}) => _guard(() async {
        final trimmed = query.trim();
        final response = await _http.getJson(
          ApiEndpoints.issues,
          queryParameters: <String, String>{
            'page': '1',
            'limit': '50',
            if (trimmed.isNotEmpty) 'search': trimmed,
          },
        );
        final rawItems = response['data'];
        if (rawItems is! List<dynamic>) {
          throw const FormatException('Missing data list in issues response.');
        }
        final parsed = rawItems
            .whereType<Map<String, dynamic>>()
            .map(IssueModel.fromJson)
            .map(_hydrateLocalPhoto)
            .toList(growable: false);

        if (trimmed.isEmpty) {
          _issues
            ..clear()
            ..addAll(parsed);
        }
        return List.unmodifiable(parsed);
      });

  @override
  IssueModel? getIssueById(String id) {
    for (final issue in _issues) {
      if (issue.id == id) return issue;
    }
    return null;
  }

  @override
  Future<IssueModel?> fetchIssueById(String id) => _guard(() async {
        final response = await _http.getJson(ApiEndpoints.issueById(id));
        final parsed = _hydrateLocalPhoto(IssueModel.fromJson(response));
        _upsertIssue(parsed);
        return parsed;
      });

  @override
  void addIssue(IssueModel issue) => _upsertIssue(issue, insertAtTop: true);

  @override
  Future<IssueModel> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
  }) =>
      _guard(() async {
        final trimmedImage = imageUrl?.trim();
        final isRemoteUrl = trimmedImage != null &&
            (trimmedImage.startsWith('http://') ||
                trimmedImage.startsWith('https://'));

        final response = await _http.postJson(
          ApiEndpoints.issues,
          body: <String, dynamic>{
            'title': title.trim(),
            'campusId': campusId.trim(),
            'sectorId': sectorId.trim(),
            'description': (description ?? '').trim(),
            if (isRemoteUrl) 'imageUrl': trimmedImage,
          },
          authenticated: true,
        );

        var created = IssueModel.fromJson(response);
        if (trimmedImage != null && trimmedImage.isNotEmpty && !isRemoteUrl) {
          _photoService.saveLocalPhoto(created.id, trimmedImage);
          created = created.copyWith(imageUrl: trimmedImage);
        } else {
          created = _hydrateLocalPhoto(created);
        }

        _upsertIssue(created, insertAtTop: true);
        return created;
      });

  @override
  Future<List<CampusModel>> fetchCampuses() => _guard(() async {
        final response = await _http.getJson(
          ApiEndpoints.campuses,
          queryParameters: const <String, String>{'page': '1', 'limit': '100'},
        );
        final rawItems = response['data'];
        if (rawItems is! List<dynamic>) return const [];
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(CampusModel.fromJson)
            .toList(growable: false);
      });

  @override
  Future<List<SectorModel>> fetchSectors(String campusId) => _guard(() async {
        final response = await _http.getJson(
          ApiEndpoints.campusSectors(campusId),
          queryParameters: const <String, String>{'page': '1', 'limit': '100'},
        );
        final rawItems = response['data'];
        if (rawItems is! List<dynamic>) return const [];
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(SectorModel.fromJson)
            .toList(growable: false);
      });

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) => _guard(
        () => _photoService.pickIssuePhotoDataUri(
          fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery,
        ),
      );

  @override
  void toggleUpvote(String id) {
    final index = _issues.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final item = _issues[index];
    _issues[index] = item.userUpvoted
        ? item.copyWith(upvotes: item.upvotes - 1, userUpvoted: false)
        : item.copyWith(
            upvotes: item.upvotes + 1,
            userUpvoted: true,
            downvotes: item.userDownvoted ? item.downvotes - 1 : item.downvotes,
            userDownvoted: false,
          );
  }

  @override
  void toggleDownvote(String id) {
    final index = _issues.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final item = _issues[index];
    _issues[index] = item.userDownvoted
        ? item.copyWith(downvotes: item.downvotes - 1, userDownvoted: false)
        : item.copyWith(
            downvotes: item.downvotes + 1,
            userDownvoted: true,
            upvotes: item.userUpvoted ? item.upvotes - 1 : item.upvotes,
            userUpvoted: false,
          );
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

  IssueModel _hydrateLocalPhoto(IssueModel issue) {
    if (issue.imageUrl != null && issue.imageUrl!.trim().isNotEmpty) {
      return issue;
    }
    final local = _photoService.readLocalPhoto(issue.id);
    if (local == null || local.isEmpty) return issue;
    return issue.copyWith(imageUrl: local);
  }

  void _upsertIssue(IssueModel issue, {bool insertAtTop = false}) {
    final index = _issues.indexWhere((e) => e.id == issue.id);
    if (index >= 0) {
      _issues[index] = issue;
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
