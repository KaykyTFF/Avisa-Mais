import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/comment_model.dart';
import '../services/api_client_service.dart';
import 'comment_repository.dart';

/// Implementação HTTP real de [CommentRepository] integrada à `avisa-mais-api`.
class HttpCommentRepository implements CommentRepository {
  final ApiClientService _http;
  final Map<String, List<CommentModel>> _cache = {};

  HttpCommentRepository({required ApiClientService apiClient})
      : _http = apiClient;

  @override
  List<CommentModel> getCachedComments(String issueId) =>
      List.unmodifiable(_cache[issueId] ?? const <CommentModel>[]);

  @override
  Future<List<CommentModel>> fetchComments(String issueId) => _guard(() async {
        final response = await _http.getJson(
          ApiEndpoints.issueComments(issueId),
          queryParameters: const <String, String>{'page': '1', 'limit': '100'},
        );
        final rawItems = response['data'];
        if (rawItems is! List<dynamic>) {
          throw const FormatException('Missing data list in comments response.');
        }
        final parsed = rawItems
            .whereType<Map<String, dynamic>>()
            .map(CommentModel.fromJson)
            .toList(growable: false);
        _cache[issueId] = List<CommentModel>.of(parsed);
        return List.unmodifiable(parsed);
      });

  @override
  Future<CommentModel> sendComment(String issueId, String content) =>
      _guard(() async {
        final cleaned = content.trim();
        if (cleaned.isEmpty) {
          throw AppException.validation(
            details: const ['Digite uma mensagem antes de enviar.'],
          );
        }
        final response = await _http.postJson(
          ApiEndpoints.issueComments(issueId),
          body: <String, dynamic>{'content': cleaned},
          authenticated: true,
        );
        final created = CommentModel.fromJson(response);
        final list = _cache.putIfAbsent(issueId, () => []);
        if (!list.any((item) => item.id == created.id)) {
          list.add(created);
        }
        return created;
      });

  @override
  Future<void> deleteComment(String issueId, String commentId) =>
      _guard(() async {
        await _http.deleteVoid(
          ApiEndpoints.issueCommentById(issueId, commentId),
          authenticated: true,
        );
        _cache[issueId]?.removeWhere((item) => item.id == commentId);
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
