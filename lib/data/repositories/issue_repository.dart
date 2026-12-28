import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/sector_model.dart';

export 'in_memory_issue_repository.dart';

/// Contrato do repositório de ocorrências, histórico, setores, fotos, votos e comentários.
abstract interface class IssueRepository {
  List<IssueModel> getIssues({String query = ''});
  Future<List<IssueModel>> fetchIssues({String query = ''});
  Future<IssueHistoryPageModel> fetchIssuesHistory({
    String query = '',
    String? status,
    bool mineOnly = false,
    String sort = 'recent',
    int page = 1,
    int limit = 50,
  });
  IssueModel? getIssueById(String id);
  Future<IssueModel?> fetchIssueById(String id);
  Future<List<IssueStatusHistoryModel>> fetchIssueStatusHistory(String issueId);
  void addIssue(IssueModel issue);
  void replaceIssue(IssueModel issue);
  Future<IssueModel> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
    List<String> imageUrls = const [],
  });
  Future<IssueModel> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
  });
  Future<void> deleteIssue(String id);
  Future<List<CampusModel>> fetchCampuses();
  Future<List<SectorModel>> fetchSectors(String campusId);
  Future<SectorModel> createSector({
    required String campusId,
    required String name,
  });
  Future<String?> pickIssuePhoto({required bool fromCamera});
  Future<List<String>> pickMultipleIssuePhotos({
    int maxCount = IssueModel.maxPhotos,
  });
  void toggleUpvote(String id);
  void toggleDownvote(String id);
  List<CommentModel> getComments(String issueId);
  void addComment(String issueId, CommentModel comment);
  int get totalCount;
  int get deletedCount;
}
