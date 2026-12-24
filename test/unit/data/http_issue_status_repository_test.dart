import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/repositories/http_issue_status_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStatusApiClient implements ApiClientService {
  String? lastPatchPath;
  Map<String, dynamic>? lastPatchBody;
  bool? lastPatchAuth;
  Map<String, dynamic> patchResponse = const {};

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
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    lastPatchPath = path;
    lastPatchBody = body;
    lastPatchAuth = authenticated;
    return patchResponse;
  }

  @override
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool authenticated = true,
  }) async =>
      const {};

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
  group('HttpIssueStatusRepository', () {
    test('sends authenticated PATCH /{id}/status and parses issue + historyEntry', () async {
      final api = _FakeStatusApiClient();
      const issueId = 'issue-uuid-status';
      api.patchResponse = const {
        'issue': {
          'id': issueId,
          'title': 'Projetor sem imagem',
          'description': 'Sala 05',
          'location': 'Setor Informática - Campus Teresina Central',
          'campusId': 'c1',
          'campusName': 'Campus Teresina Central',
          'sectorId': 's1',
          'sectorName': 'Setor Informática',
          'authorId': 'u1',
          'authorName': 'Maria Silva',
          'status': 'IN_PROGRESS',
          'statusLabel': 'Em andamento',
          'upvotes': 3,
          'downvotes': 0,
          'userUpvoted': true,
          'userDownvoted': false,
          'createdAt': '2026-12-10T10:00:00Z',
          'updatedAt': '2026-12-10T11:00:00Z',
        },
        'historyEntry': {
          'id': 'hist-uuid-2',
          'fromStatus': 'PENDING',
          'fromStatusLabel': 'Pendente',
          'toStatus': 'IN_PROGRESS',
          'toStatusLabel': 'Em andamento',
          'changedById': 'staff-1',
          'changedByName': 'Equipe TI',
          'note': 'Técnico a caminho.',
          'createdAt': '2026-12-10T11:00:00Z',
        },
      };

      final repo = HttpIssueStatusRepository(apiClient: api);
      final result = await repo.changeStatus(
        issueId: issueId,
        status: 'in_progress',
        note: '  Técnico a caminho.  ',
      );

      expect(api.lastPatchPath, equals(ApiEndpoints.issueStatus(issueId)));
      expect(api.lastPatchAuth, isTrue);
      expect(
        api.lastPatchBody,
        equals({'status': 'IN_PROGRESS', 'note': 'Técnico a caminho.'}),
      );
      expect(result.issue.status, equals('Em andamento'));
      expect(result.issue.statusCode, equals('IN_PROGRESS'));
      expect(result.historyEntry.fromStatusLabel, equals('Pendente'));
      expect(result.historyEntry.toStatusLabel, equals('Em andamento'));
      expect(result.historyEntry.changedByName, equals('Equipe TI'));
    });
  });
}
