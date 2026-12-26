import '../../../core/errors/app_exception.dart';
import '../../../data/models/issue_history_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/models/issue_status_change_model.dart';
import '../../../data/repositories/issue_repository.dart';

/// Coordena mutações (criação, edição, exclusão, foto e detalhe) de ocorrências.
class IssueMutationCoordinator {
  final IssueRepository repository;
  bool isSubmitting = false;
  bool isLoadingDetail = false;
  bool isDeleting = false;
  final Map<String, List<IssueStatusHistoryModel>> _statusHistoryByIssue = {};

  IssueMutationCoordinator({required this.repository});

  List<IssueStatusHistoryModel> getStatusHistory(String issueId) =>
      List.unmodifiable(_statusHistoryByIssue[issueId] ?? const []);

  void applyStatusChange(IssueStatusChangeResultModel result) {
    repository.replaceIssue(result.issue);
    final list = List<IssueStatusHistoryModel>.of(
      _statusHistoryByIssue[result.issue.id] ?? const [],
    )..add(result.historyEntry);
    _statusHistoryByIssue[result.issue.id] = list;
  }

  Future<String?> pickIssuePhoto({
    required bool fromCamera,
    required void Function(AppException?) onError,
    required void Function() onNotify,
  }) async {
    onError(null);
    try {
      return await repository.pickIssuePhoto(fromCamera: fromCamera);
    } catch (error) {
      onError(AppException.fromError(error));
      onNotify();
      return null;
    }
  }

  Future<List<String>> pickMultipleIssuePhotos({
    required int maxCount,
    required void Function(AppException?) onError,
    required void Function() onNotify,
  }) async {
    onError(null);
    try {
      return await repository.pickMultipleIssuePhotos(maxCount: maxCount);
    } catch (error) {
      onError(AppException.fromError(error));
      onNotify();
      return const [];
    }
  }

  Future<IssueModel?> createIssue({
    required String title,
    required String campusId,
    required String sectorId,
    String? locationLabel,
    String? description,
    String? imageUrl,
    List<String> imageUrls = const [],
    required void Function(AppException?) onError,
    required void Function() onNotify,
    required void Function() onSuccess,
    required void Function(AppException) onErrorState,
  }) async {
    if (isSubmitting) return null;
    isSubmitting = true;
    onError(null);
    onNotify();
    try {
      final created = await repository.createIssue(
        title: title,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
        description: description,
        imageUrl: imageUrl,
        imageUrls: imageUrls,
      );
      isSubmitting = false;
      onSuccess();
      return created;
    } catch (error) {
      isSubmitting = false;
      final appError = AppException.fromError(error);
      onError(appError);
      onErrorState(appError);
      return null;
    }
  }

  Future<IssueModel?> updateIssue({
    required String id,
    String? title,
    String? description,
    String? campusId,
    String? sectorId,
    String? locationLabel,
    required void Function(AppException?) onError,
    required void Function() onNotify,
    required void Function() onSuccess,
  }) async {
    if (isSubmitting) return null;
    isSubmitting = true;
    onError(null);
    onNotify();
    try {
      final updated = await repository.updateIssue(
        id: id,
        title: title,
        description: description,
        campusId: campusId,
        sectorId: sectorId,
        locationLabel: locationLabel,
      );
      isSubmitting = false;
      onSuccess();
      return updated;
    } catch (error) {
      isSubmitting = false;
      onError(AppException.fromError(error));
      onNotify();
      return null;
    }
  }

  Future<IssueModel?> loadIssueDetail(
    String issueId, {
    required void Function(AppException?) onError,
    required void Function() onNotify,
    required void Function() onSuccess,
  }) async {
    if (isLoadingDetail) return repository.getIssueById(issueId);
    isLoadingDetail = true;
    onError(null);
    onNotify();
    try {
      final detail = await repository.fetchIssueById(issueId);
      _statusHistoryByIssue[issueId] =
          await repository.fetchIssueStatusHistory(issueId);
      isLoadingDetail = false;
      onSuccess();
      return detail;
    } catch (error) {
      isLoadingDetail = false;
      onError(AppException.fromError(error));
      onNotify();
      return repository.getIssueById(issueId);
    }
  }

  Future<bool> deleteIssue(
    String id, {
    required void Function(AppException?) onError,
    required void Function() onNotify,
    required void Function() onSuccess,
  }) async {
    if (isDeleting) return false;
    isDeleting = true;
    onError(null);
    onNotify();
    try {
      await repository.deleteIssue(id);
      _statusHistoryByIssue.remove(id);
      isDeleting = false;
      onSuccess();
      return true;
    } catch (error) {
      isDeleting = false;
      onError(AppException.fromError(error));
      onNotify();
      return false;
    }
  }
}
