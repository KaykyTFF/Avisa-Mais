import '../../core/errors/app_exception.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';
import '../services/issue_photo_service.dart';
import '../services/profile_photo_service.dart';
import 'in_memory_issue_fixtures.dart';

/// Contrato do repositório de ocorrências, setores, fotos, votos e comentários.
abstract interface class IssueRepository {
  List<IssueModel> getIssues({String query = ''});
  Future<List<IssueModel>> fetchIssues({String query = ''});
  IssueModel? getIssueById(String id);
  Future<IssueModel?> fetchIssueById(String id);
  void addIssue(IssueModel issue);
  Future<IssueModel> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
  });
  Future<List<CampusModel>> fetchCampuses();
  Future<List<SectorModel>> fetchSectors(String campusId);
  Future<String?> pickIssuePhoto({required bool fromCamera});
  void toggleUpvote(String id);
  void toggleDownvote(String id);
  List<CommentModel> getComments(String issueId);
  void addComment(String issueId, CommentModel comment);
  int get totalCount;
}

/// Implementação local em memória de [IssueRepository].
class InMemoryIssueRepository implements IssueRepository {
  final List<IssueModel> _issues = [];
  final Map<String, List<CommentModel>> _comments = {};
  final IssuePhotoService _photoService;

  InMemoryIssueRepository({
    bool seedDefaults = true,
    IssuePhotoService? photoService,
  }) : _photoService = photoService ?? InMemoryIssuePhotoService() {
    if (seedDefaults) {
      _issues.addAll(InMemoryIssueFixtures.defaultIssues);
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
    }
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
  IssueModel? getIssueById(String id) {
    for (final issue in _issues) {
      if (issue.id == id) return issue;
    }
    return null;
  }

  @override
  Future<IssueModel?> fetchIssueById(String id) async => getIssueById(id);

  @override
  void addIssue(IssueModel issue) => _issues.insert(0, issue);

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
      description: cleanDesc.isNotEmpty ? cleanDesc : null,
      imageUrl: imageUrl,
      upvotes: 0,
      downvotes: 0,
      createdAt: DateTime.now().toUtc(),
    );
    _issues.insert(0, created);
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
      (i) => SectorModel(
        id: '${campusId}_s${i + 1}',
        campusId: campusId,
        name: names[i],
      ),
      growable: false,
    );
  }

  @override
  Future<String?> pickIssuePhoto({required bool fromCamera}) =>
      _photoService.pickIssuePhotoDataUri(
        fromCamera ? PhotoPickSource.camera : PhotoPickSource.gallery,
      );

  @override
  void toggleUpvote(String id) {
    final i = _issues.indexWhere((e) => e.id == id);
    if (i == -1) return;
    final item = _issues[i];
    _issues[i] = item.userUpvoted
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
    final i = _issues.indexWhere((e) => e.id == id);
    if (i == -1) return;
    final item = _issues[i];
    _issues[i] = item.userDownvoted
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
}
