import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/repositories/http_comment_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeChatApiClient implements ApiClientService {
  final Map<String, Map<String, dynamic>> getResponses = {};
  Map<String, dynamic> postResponse = const {};
  String? lastPostPath;
  Map<String, dynamic>? lastPostBody;
  bool? lastPostAuth;
  String? lastDeletePath;
  bool? lastDeleteAuth;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async =>
      getResponses[path] ?? const {'data': <dynamic>[]};

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    lastPostAuth = authenticated;
    return postResponse;
  }

  @override
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool authenticated = true,
  }) async =>
      const {};

  @override
  Future<void> deleteVoid(String path, {bool authenticated = true}) async {
    lastDeletePath = path;
    lastDeleteAuth = authenticated;
  }

  @override
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    bool authenticated = true,
  }) async =>
      const {};

  @override
  void dispose() {}
}

void main() {
  group('HttpCommentRepository', () {
    test('fetches, sends, caches, and deletes issue chat comments via API', () async {
      final api = _FakeChatApiClient();
      const issueId = 'issue-uuid-1';
      const commentJson = <String, dynamic>{
        'id': 'comment-uuid-1',
        'issueId': issueId,
        'authorId': 'user-uuid-1',
        'userName': 'Mariana Silva',
        'userRole': 'Aluno - Campus Teresina Central',
        'authorRole': 'STUDENT',
        'content': 'Ainda está sem sinal na sala 10.',
        'isOfficial': false,
        'createdAt': '2026-12-10T15:00:00Z',
      };

      api.getResponses[ApiEndpoints.issueComments(issueId)] = const {
        'data': [commentJson],
        'meta': {'page': 1, 'limit': 100, 'total': 1, 'totalPages': 1},
      };
      api.postResponse = const {
        'id': 'comment-uuid-2',
        'issueId': issueId,
        'authorId': 'staff-uuid-1',
        'userName': 'Equipe TI',
        'userRole': 'Equipe Técnica - Campus Teresina Central',
        'authorRole': 'STAFF',
        'content': 'Cabo trocado agora.',
        'isOfficial': true,
        'createdAt': '2026-12-10T15:05:00Z',
      };

      final repo = HttpCommentRepository(apiClient: api);
      final initial = await repo.fetchComments(issueId);
      expect(initial, hasLength(1));
      expect(initial.first.authorId, equals('user-uuid-1'));
      expect(initial.first.isOfficial, isFalse);

      final created = await repo.sendComment(issueId, '  Cabo trocado agora.  ');
      expect(api.lastPostPath, equals(ApiEndpoints.issueComments(issueId)));
      expect(api.lastPostAuth, isTrue);
      expect(api.lastPostBody, equals({'content': 'Cabo trocado agora.'}));
      expect(created.isOfficial, isTrue);
      expect(repo.getCachedComments(issueId), hasLength(2));

      await repo.deleteComment(issueId, 'comment-uuid-1');
      expect(
        api.lastDeletePath,
        equals(ApiEndpoints.issueCommentById(issueId, 'comment-uuid-1')),
      );
      expect(api.lastDeleteAuth, isTrue);
      expect(repo.getCachedComments(issueId), hasLength(1));
      expect(repo.getCachedComments(issueId).first.id, equals('comment-uuid-2'));
    });
  });
}
