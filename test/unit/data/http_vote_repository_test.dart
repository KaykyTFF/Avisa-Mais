import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/repositories/http_vote_repository.dart';
import 'package:a_plus/data/repositories/vote_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeVoteApiClient implements ApiClientService {
  String? lastPutPath;
  Map<String, dynamic>? lastPutBody;
  bool? lastPutAuth;
  String? lastDeletePath;
  bool? lastDeleteAuth;
  Map<String, dynamic> putResponse = const {};
  Map<String, dynamic> deleteResponse = const {};

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    lastPutPath = path;
    lastPutBody = body;
    lastPutAuth = authenticated;
    return putResponse;
  }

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
  }) async {
    lastDeletePath = path;
    lastDeleteAuth = authenticated;
    return deleteResponse;
  }

  @override
  Future<void> deleteVoid(String path, {bool authenticated = true}) async {}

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
  group('HttpVoteRepository', () {
    test('sends authenticated PUT and DELETE vote requests and parses summary', () async {
      final api = _FakeVoteApiClient();
      const issueId = 'issue-uuid-vote';
      api.putResponse = const {
        'issueId': issueId,
        'upvotes': 4,
        'downvotes': 1,
        'userVote': 'UP',
        'userUpvoted': true,
        'userDownvoted': false,
      };
      api.deleteResponse = const {
        'issueId': issueId,
        'upvotes': 3,
        'downvotes': 1,
        'userVote': null,
        'userUpvoted': false,
        'userDownvoted': false,
      };

      final repo = HttpVoteRepository(apiClient: api);

      final casted = await repo.castVote(issueId, VoteDirection.up);
      expect(api.lastPutPath, equals(ApiEndpoints.issueVote(issueId)));
      expect(api.lastPutAuth, isTrue);
      expect(api.lastPutBody, equals({'type': 'UP'}));
      expect(casted.issueId, equals(issueId));
      expect(casted.upvotes, equals(4));
      expect(casted.downvotes, equals(1));
      expect(casted.userVote, equals('UP'));
      expect(casted.userUpvoted, isTrue);
      expect(casted.userDownvoted, isFalse);

      final removed = await repo.removeVote(issueId);
      expect(api.lastDeletePath, equals(ApiEndpoints.issueVote(issueId)));
      expect(api.lastDeleteAuth, isTrue);
      expect(removed.upvotes, equals(3));
      expect(removed.userVote, isNull);
      expect(removed.userUpvoted, isFalse);
      expect(removed.userDownvoted, isFalse);
    });
  });
}
