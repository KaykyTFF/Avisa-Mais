import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/user_model.dart';
import 'package:a_plus/data/repositories/comment_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/local_data_store_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'App runtime composition starts cleanly with zero fake issues or comments when seedDefaultDemoData is false',
    () async {
      final deps = AppDependencies.create(
        secureStorage: InMemorySecureStorageService(),
        localDataStore: InMemoryLocalDataStoreService(),
        useRemoteApi: false,
        seedDefaultDemoData: false,
      );
      expect(await deps.issueRepository.fetchIssues(), isEmpty);
      expect(await deps.commentRepository.fetchComments('1'), isEmpty);
    },
  );

  test(
    'InMemoryIssueRepository and InMemoryCommentRepository persist published issues, custom sectors and comments across reloads',
    () async {
      final sharedStore = InMemoryLocalDataStoreService();
      const studentUser = UserModel(
        id: 'student_01',
        name: 'Aluno IFPI',
        email: 'aluno@ifpi.edu.br',
        matricula: '20261001',
        campus: 'Campus Teresina Central',
        campusId: 'c1',
        role: 'STUDENT',
      );
      const sectorUser = UserModel(
        id: 'staff_info',
        name: 'Informática',
        email: 'informatica@ifpi.edu.br',
        matricula: '',
        campus: 'Campus Teresina Central',
        campusId: 'c1',
        sector: 'Informática',
        sectorId: 'c1_s2',
        role: 'STAFF',
      );

      UserModel activeUser = sectorUser;
      final issueRepo1 = InMemoryIssueRepository(
        localStore: sharedStore,
        currentUserProvider: () => activeUser,
      );
      final commentRepo1 = InMemoryCommentRepository(
        localStore: sharedStore,
        currentUserProvider: () => activeUser,
      );

      final createdSector = await issueRepo1.createSector(
        campusId: 'c1',
        name: 'Sala C-04',
      );
      activeUser = studentUser;
      final createdIssue = await issueRepo1.createIssue(
        title: 'Switch sem internet na sala C-04',
        campusId: 'c1',
        sectorId: createdSector.id,
        locationLabel: 'Sala C-04 - Campus Teresina Central',
        description: 'Sem conexão desde cedo.',
      );
      activeUser = sectorUser;
      final createdComment = await commentRepo1.sendComment(
        createdIssue.id,
        'Equipe de Informática a caminho!',
      );
      expect(createdComment.userRole, equals('Responsável • Informática'));
      expect(createdComment.isOfficial, isTrue);

      // Simulate app restart with fresh repositories sharing the same LocalDataStoreService
      final issueRepo2 = InMemoryIssueRepository(
        localStore: sharedStore,
        currentUserProvider: () => sectorUser,
      );
      final commentRepo2 = InMemoryCommentRepository(
        localStore: sharedStore,
        currentUserProvider: () => sectorUser,
      );

      final loadedIssues = await issueRepo2.fetchIssues();
      expect(loadedIssues.any((i) => i.id == createdIssue.id), isTrue);

      final loadedSectors = await issueRepo2.fetchSectors('c1');
      expect(loadedSectors.any((s) => s.name == 'Sala C-04'), isTrue);

      final loadedComments = await commentRepo2.fetchComments(createdIssue.id);
      expect(loadedComments.length, equals(1));
      expect(loadedComments.first.content, equals('Equipe de Informática a caminho!'));
    },
  );

  test(
    'Profile stats and History metrics stay 100% in sync across create, vote, resolve and delete',
    () async {
      final deps = AppDependencies.create(
        secureStorage: InMemorySecureStorageService(),
        localDataStore: InMemoryLocalDataStoreService(),
        useRemoteApi: false,
        seedDefaultDemoData: false,
      );
      final user = deps.authViewModel.currentUser!;

      // Initial empty state
      await deps.historyViewModel.loadHistory();
      var stats = UserIssueStatsModel.computeForUser(
        user: user,
        issues: deps.issueViewModel.allIssues,
        preferLiveIssues: true,
      );
      expect(stats.publishedCount, 0);
      expect(stats.availableSlots, 3);
      expect(deps.historyViewModel.metrics.total, 0);

      // 1. Create active issue -> Published 1, Available 2/3, History Pending 1
      final created = await deps.issueViewModel.createIssue(
        title: 'Tomada queimada',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      expect(created, isNotNull);
      await deps.historyViewModel.loadHistory();
      stats = UserIssueStatsModel.computeForUser(
        user: user,
        issues: deps.issueViewModel.allIssues,
        preferLiveIssues: true,
      );
      expect(stats.publishedCount, 1);
      expect(stats.availableSlots, 2);
      expect(deps.historyViewModel.metrics.total, 1);
      expect(deps.historyViewModel.metrics.pending, 1);
      expect(deps.historyViewModel.metrics.resolved, 0);

      // 2. Upvote -> Apoios (Up) becomes 1
      await deps.issueViewModel.submitUpvote(created!.id);
      stats = UserIssueStatsModel.computeForUser(
        user: user,
        issues: deps.issueViewModel.allIssues,
        preferLiveIssues: true,
      );
      expect(stats.upvotesCount, 1);

      // 3. Mark as RESOLVED -> Available returns to 3/3, History Resolved 1 / Pending 0
      await deps.issueStatusViewModel.changeStatus(
        issueId: created.id,
        status: 'RESOLVED',
      );
      await deps.historyViewModel.loadHistory();
      stats = UserIssueStatsModel.computeForUser(
        user: user,
        issues: deps.issueViewModel.allIssues,
        preferLiveIssues: true,
      );
      expect(stats.publishedCount, 1);
      expect(stats.availableSlots, 3);
      expect(deps.historyViewModel.metrics.total, 1);
      expect(deps.historyViewModel.metrics.resolved, 1);
      expect(deps.historyViewModel.metrics.pending, 0);

      // 4. Delete issue -> Everything returns to 0 / 3/3
      await deps.issueViewModel.deleteIssue(created.id);
      await deps.historyViewModel.loadHistory();
      stats = UserIssueStatsModel.computeForUser(
        user: user,
        issues: deps.issueViewModel.allIssues,
        preferLiveIssues: true,
      );
      expect(stats.publishedCount, 0);
      expect(stats.availableSlots, 3);
      expect(stats.upvotesCount, 0);
      expect(deps.historyViewModel.metrics.total, 0);
    },
  );
}
