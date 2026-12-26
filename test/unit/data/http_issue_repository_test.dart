import 'package:a_plus/core/network/api_endpoints.dart';
import 'package:a_plus/data/repositories/http_issue_repository.dart';
import 'package:a_plus/data/services/api_client_service.dart';
import 'package:a_plus/data/services/issue_photo_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient implements ApiClientService {
  final Map<String, Map<String, dynamic>> getResponses = {};
  Map<String, String>? lastGetQuery;
  bool? lastGetAuth;
  Map<String, dynamic>? lastPostBody;
  String? lastPostPath;
  bool? lastPostAuth;
  Map<String, dynamic> postResponse = const {};
  String? lastPatchPath;
  Map<String, dynamic>? lastPatchBody;
  bool? lastPatchAuth;
  Map<String, dynamic> patchResponse = const {};
  String? lastDeletePath;
  bool? lastDeleteAuth;
  String? lastMultipartPath;
  String? lastMultipartFilename;
  int multipartCallCount = 0;
  Map<String, dynamic> multipartResponse = const {};
  Map<String, dynamic> Function(int callIndex)? multipartResponseBuilder;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async {
    lastGetQuery = queryParameters;
    lastGetAuth = authenticated;
    return getResponses[path] ?? const {'data': <dynamic>[]};
  }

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
  }) async {
    multipartCallCount++;
    lastMultipartPath = path;
    lastMultipartFilename = filename;
    return multipartResponseBuilder?.call(multipartCallCount) ?? multipartResponse;
  }

  @override
  void dispose() {}
}

void main() {
  group('HttpIssueRepository', () {
    test(
      'uploads picked issue photo to MinIO/S3, creates issue with URL, and hydrates detail',
      () async {
        final api = _FakeApiClient();
        final photoService = InMemoryIssuePhotoService(
          nextPickedDataUri: 'data:image/png;base64,iVBORw0KGgo=',
        );
        final repo = HttpIssueRepository(
          apiClient: api,
          photoService: photoService,
        );

        const uploadedUrl =
            'http://localhost:9000/avisa-mais-media/issues/2026/12/sample.png';
        api.multipartResponse = const {
          'url': uploadedUrl,
          'key': 'issues/2026/12/sample.png',
          'contentType': 'image/png',
          'sizeBytes': 8,
          'width': 1,
          'height': 1,
        };

        const apiIssueJson = <String, dynamic>{
          'id': 'issue-uuid-1',
          'title': 'Ventilador quebrado',
          'description': 'Não liga na sala 05.',
          'location': 'Setor Informática - Campus Teresina Central',
          'campusId': 'campus-1',
          'campusName': 'Campus Teresina Central',
          'sectorId': 'sector-1',
          'sectorName': 'Setor Informática',
          'authorId': 'user-1',
          'authorName': 'Maria Silva',
          'status': 'PENDING',
          'statusLabel': 'Pendente',
          'upvotes': 0,
          'downvotes': 0,
          'userUpvoted': false,
          'userDownvoted': false,
          'imageUrl': uploadedUrl,
          'createdAt': '2026-12-06T03:00:00Z',
          'updatedAt': '2026-12-06T03:00:00Z',
        };
        api.postResponse = apiIssueJson;
        api.getResponses[ApiEndpoints.issueById('issue-uuid-1')] = apiIssueJson;
        api.getResponses[ApiEndpoints.issues] = const {
          'data': [apiIssueJson],
          'meta': {'page': 1, 'limit': 50, 'total': 1, 'totalPages': 1},
        };

        final pickedPhoto = await repo.pickIssuePhoto(fromCamera: false);
        expect(pickedPhoto, startsWith('data:image/png;base64,'));

        final created = await repo.createIssue(
          title: 'Ventilador quebrado',
          campusId: 'campus-1',
          sectorId: 'sector-1',
          description: 'Não liga na sala 05.',
          imageUrl: pickedPhoto,
        );

        expect(api.lastMultipartPath, equals(ApiEndpoints.uploadIssueImage));
        expect(api.lastMultipartFilename, equals('upload.png'));
        expect(api.lastPostPath, equals(ApiEndpoints.issues));
        expect(api.lastPostAuth, isTrue);
        expect(api.lastPostBody?['imageUrl'], equals(uploadedUrl));
        expect(created.id, equals('issue-uuid-1'));
        expect(created.status, equals('Pendente'));
        expect(created.imageUrl, equals(uploadedUrl));

        final detail = await repo.fetchIssueById('issue-uuid-1');
        expect(detail, isNotNull);
        expect(detail!.imageUrl, equals(uploadedUrl));
        expect(detail.authorName, equals('Maria Silva'));

        final feed = await repo.fetchIssues();
        expect(feed, hasLength(1));
        expect(feed.first.imageUrl, equals(uploadedUrl));
      },
    );

    test('fetches campuses and sectors from API', () async {
      final api = _FakeApiClient();
      api.getResponses[ApiEndpoints.campuses] = const {
        'data': [
          {'id': 'c1', 'name': 'Campus Teresina Central', 'code': 'CATCE'},
        ],
      };
      api.getResponses[ApiEndpoints.campusSectors('c1')] = const {
        'data': [
          {'id': 's1', 'campusId': 'c1', 'name': 'Setor Informática'},
        ],
      };

      final repo = HttpIssueRepository(apiClient: api);
      final campuses = await repo.fetchCampuses();
      final sectors = await repo.fetchSectors('c1');

      expect(campuses, hasLength(1));
      expect(campuses.first.code, equals('CATCE'));
      expect(sectors, hasLength(1));
      expect(sectors.first.name, equals('Setor Informática'));
    });

    test('fetches issues history metrics and issue status timeline', () async {
      final api = _FakeApiClient();
      api.getResponses[ApiEndpoints.issuesHistory] = const {
        'metrics': {
          'total': 3,
          'resolved': 1,
          'inProgress': 1,
          'pending': 1,
          'totalUpvotes': 14,
        },
        'data': [
          {
            'id': 'issue-uuid-2',
            'title': 'Projetor sem imagem',
            'description': 'Sala 10 sem vídeo.',
            'location': 'Setor Informática - Campus Teresina Central',
            'status': 'IN_PROGRESS',
            'statusLabel': 'Em andamento',
            'upvotes': 9,
            'downvotes': 1,
            'createdAt': '2026-12-08T12:00:00Z',
          },
        ],
        'meta': {'page': 1, 'limit': 50, 'total': 1, 'totalPages': 1},
      };
      api.getResponses[ApiEndpoints.issueHistory('issue-uuid-2')] = const {
        'issueId': 'issue-uuid-2',
        'entries': [
          {
            'id': 'hist-1',
            'fromStatus': null,
            'fromStatusLabel': null,
            'toStatus': 'PENDING',
            'toStatusLabel': 'Pendente',
            'changedById': 'u1',
            'changedByName': 'Maria Silva',
            'note': 'Ocorrência criada.',
            'createdAt': '2026-12-08T12:00:00Z',
          },
          {
            'id': 'hist-2',
            'fromStatus': 'PENDING',
            'fromStatusLabel': 'Pendente',
            'toStatus': 'IN_PROGRESS',
            'toStatusLabel': 'Em andamento',
            'changedById': 'staff-1',
            'changedByName': 'Suporte TI',
            'note': 'Equipe a caminho.',
            'createdAt': '2026-12-08T13:00:00Z',
          },
        ],
      };

      final repo = HttpIssueRepository(apiClient: api);
      final history = await repo.fetchIssuesHistory(
        mineOnly: true,
        status: 'IN_PROGRESS',
        sort: 'most_voted',
      );
      expect(api.lastGetAuth, isTrue);
      expect(api.lastGetQuery?['mine'], equals('true'));
      expect(api.lastGetQuery?['status'], equals('IN_PROGRESS'));
      expect(api.lastGetQuery?['sort'], equals('most_voted'));
      expect(history.metrics.total, equals(3));
      expect(history.metrics.totalUpvotes, equals(14));
      expect(history.items.first.status, equals('Em andamento'));

      final timeline = await repo.fetchIssueStatusHistory('issue-uuid-2');
      expect(timeline, hasLength(2));
      expect(timeline.last.fromStatusLabel, equals('Pendente'));
      expect(timeline.last.toStatusLabel, equals('Em andamento'));
    });

    test('updates and soft-deletes an issue via PATCH and DELETE endpoints', () async {
      final api = _FakeApiClient();
      const issueId = 'issue-uuid-edit';
      api.patchResponse = const {
        'id': issueId,
        'title': 'Projetor atualizado',
        'description': 'Descrição editada',
        'location': 'Biblioteca - Campus Teresina Central',
        'campusId': 'c1',
        'campusName': 'Campus Teresina Central',
        'sectorId': 's2',
        'sectorName': 'Biblioteca',
        'authorId': 'u1',
        'authorName': 'Maria Silva',
        'status': 'PENDING',
        'statusLabel': 'Pendente',
        'upvotes': 2,
        'downvotes': 0,
        'userUpvoted': true,
        'userDownvoted': false,
        'createdAt': '2026-12-08T12:00:00Z',
        'updatedAt': '2026-12-08T14:00:00Z',
      };

      final repo = HttpIssueRepository(apiClient: api);
      final updated = await repo.updateIssue(
        id: issueId,
        title: '  Projetor atualizado  ',
        description: '  Descrição editada  ',
        campusId: 'c1',
        sectorId: 's2',
      );
      expect(api.lastPatchPath, equals(ApiEndpoints.issueById(issueId)));
      expect(api.lastPatchAuth, isTrue);
      expect(
        api.lastPatchBody,
        equals({
          'title': 'Projetor atualizado',
          'description': 'Descrição editada',
          'campusId': 'c1',
          'sectorId': 's2',
        }),
      );
      expect(updated.title, equals('Projetor atualizado'));
      expect(repo.getIssueById(issueId)?.title, equals('Projetor atualizado'));

      await repo.deleteIssue(issueId);
      expect(api.lastDeletePath, equals(ApiEndpoints.issueById(issueId)));
      expect(api.lastDeleteAuth, isTrue);
      expect(repo.getIssueById(issueId), isNull);
    });

    test(
      'uploads up to 5 issue photos, sends cover imageUrl, and hydrates multi-photo gallery',
      () async {
        final api = _FakeApiClient();
        const samplePng = 'data:image/png;base64,iVBORw0KGgo=';
        final photoService = InMemoryIssuePhotoService(
          nextPickedDataUris: List.filled(6, samplePng),
        );
        final repo = HttpIssueRepository(
          apiClient: api,
          photoService: photoService,
        );

        api.multipartResponseBuilder = (i) => {
              'url': 'http://localhost:9000/avisa-mais-media/issues/photo_$i.png',
              'key': 'issues/photo_$i.png',
              'contentType': 'image/png',
              'sizeBytes': 8,
            };

        const apiIssueJson = <String, dynamic>{
          'id': 'issue-multi-1',
          'title': 'Telhado com goteira',
          'description': 'Água escorrendo no corredor.',
          'location': 'Bloco B - Campus Teresina Central',
          'campusId': 'campus-1',
          'sectorId': 'sector-1',
          'status': 'PENDING',
          'statusLabel': 'Pendente',
          'upvotes': 0,
          'downvotes': 0,
          'imageUrl': 'http://localhost:9000/avisa-mais-media/issues/photo_1.png',
          'createdAt': '2026-12-06T03:00:00Z',
        };
        api.postResponse = apiIssueJson;
        api.getResponses[ApiEndpoints.issueById('issue-multi-1')] = apiIssueJson;

        final picked = await repo.pickMultipleIssuePhotos();
        expect(picked, hasLength(5));

        final created = await repo.createIssue(
          title: 'Telhado com goteira',
          campusId: 'campus-1',
          sectorId: 'sector-1',
          description: 'Água escorrendo no corredor.',
          imageUrl: picked.first,
          imageUrls: picked,
        );

        expect(api.multipartCallCount, equals(5));
        expect(
          api.lastPostBody?['imageUrl'],
          equals('http://localhost:9000/avisa-mais-media/issues/photo_1.png'),
        );
        expect(api.lastPostBody?.containsKey('imageUrls'), isFalse);
        expect(created.galleryImages, hasLength(5));

        final detail = await repo.fetchIssueById('issue-multi-1');
        expect(detail, isNotNull);
        expect(detail!.galleryImages, hasLength(5));
        expect(
          detail.galleryImages.last,
          equals('http://localhost:9000/avisa-mais-media/issues/photo_5.png'),
        );
      },
    );
  });
}
