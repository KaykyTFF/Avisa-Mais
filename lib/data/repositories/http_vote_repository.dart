import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/issue_vote_model.dart';
import '../services/api_client_service.dart';
import 'vote_repository.dart';

/// Implementação HTTP real de [VoteRepository] integrada à `avisa-mais-api`.
class HttpVoteRepository implements VoteRepository {
  final ApiClientService _http;

  HttpVoteRepository({required ApiClientService apiClient}) : _http = apiClient;

  @override
  Future<IssueVoteResultModel> castVote(
    String issueId,
    VoteDirection direction,
  ) =>
      _guard(() async {
        final response = await _http.putJson(
          ApiEndpoints.issueVote(issueId),
          body: <String, dynamic>{'type': direction.apiValue},
          authenticated: true,
        );
        return IssueVoteResultModel.fromJson(response);
      });

  @override
  Future<IssueVoteResultModel> removeVote(String issueId) => _guard(() async {
        final response = await _http.deleteJson(
          ApiEndpoints.issueVote(issueId),
          authenticated: true,
        );
        return IssueVoteResultModel.fromJson(response);
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
