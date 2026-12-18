import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/issue_status_change_model.dart';
import '../services/api_client_service.dart';
import 'issue_status_repository.dart';

/// Implementação HTTP real de [IssueStatusRepository] (`PATCH /api/v1/issues/{id}/status`).
class HttpIssueStatusRepository implements IssueStatusRepository {
  final ApiClientService _http;

  HttpIssueStatusRepository({required ApiClientService apiClient})
      : _http = apiClient;

  @override
  Future<IssueStatusChangeResultModel> changeStatus({
    required String issueId,
    required String status,
    String note = '',
  }) async {
    try {
      final res = await _http.patchJson(
        ApiEndpoints.issueStatus(issueId),
        body: <String, dynamic>{
          'status': status.trim().toUpperCase(),
          'note': note.trim(),
        },
        authenticated: true,
      );
      return IssueStatusChangeResultModel.fromJson(res);
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
