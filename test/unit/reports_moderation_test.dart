import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/report_model.dart';
import 'package:a_plus/data/models/user_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/report_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/reports/viewmodels/reports_viewmodel.dart';
import 'package:a_plus/features/reports/views/moderation_screen.dart';
import 'package:a_plus/routes/app_router.dart';
import 'package:a_plus/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _makeUser({required String id, required String role, String name = 'Usuário'}) {
  return UserModel(
    id: id,
    name: name,
    email: '$id@ifpi.edu.br',
    matricula: '20260001',
    campus: 'Campus Paulistana',
    role: role,
  );
}

void main() {
  tearDown(AppDependencies.resetForTesting);

  group('UserModel RBAC & ReportModel serialization', () {
    test('distinguishes STUDENT, STAFF and ADMIN moderation permissions', () {
      final student = _makeUser(id: 'u1', role: 'STUDENT');
      final staff = _makeUser(id: 'u2', role: 'STAFF');
      final admin = _makeUser(id: 'u3', role: 'ADMIN');

      expect(student.canModerate, isFalse);
      expect(student.isAdmin, isFalse);
      expect(staff.canModerate, isTrue);
      expect(staff.isAdmin, isFalse);
      expect(admin.canModerate, isTrue);
      expect(admin.isAdmin, isTrue);
    });

    test('parses ReportModerationQueueModel from backend API JSON', () {
      final parsed = ReportModerationQueueModel.fromJson({
        'summary': {'total': 3, 'open': 1, 'inReview': 1, 'resolved': 1, 'dismissed': 0},
        'data': [
          {
            'id': 'rep-1',
            'reporterId': 'u-1',
            'reporterName': 'Maria',
            'targetType': 'ISSUE',
            'targetTypeLabel': 'Ocorrência',
            'targetId': 'iss-1',
            'reason': 'OFFENSIVE',
            'reasonLabel': 'Linguagem ofensiva ou assédio',
            'description': 'Conteúdo inadequado.',
            'status': 'OPEN',
            'statusLabel': 'Aberta',
            'actionTaken': 'NONE',
            'actionTakenLabel': 'Nenhuma ação',
            'moderationNote': '',
            'createdAt': '2026-12-28T12:00:00Z',
            'updatedAt': '2026-12-28T12:00:00Z',
          },
        ],
        'meta': {'page': 1, 'limit': 20, 'total': 1, 'totalPages': 1},
      });

      expect(parsed.summary.pendingCount, 2);
      expect(parsed.items.length, 1);
      expect(parsed.items.first.isOpen, isTrue);
      expect(parsed.items.first.toJson()['targetType'], 'ISSUE');
    });
  });

  group('ReportsViewModel', () {
    test('enforces RBAC on queue and supports submit, filter and moderate flows', () async {
      UserModel? activeUser = _makeUser(id: 'stu-1', role: 'STUDENT', name: 'Aluno');
      final repo = InMemoryReportRepository(currentUserProvider: () => activeUser);
      ReportModel? moderatedCallbackItem;
      final vm = ReportsViewModel(
        repository: repo,
        onReportModerated: (item) => moderatedCallbackItem = item,
      );

      // Aluno consegue enviar denúncia
      final created = await vm.submitReport(
        targetType: 'ISSUE',
        targetId: 'issue-99',
        reason: 'OFFENSIVE',
        description: 'Texto ofensivo.',
      );
      expect(created, isNotNull);
      expect(vm.myReports.length, 1);

      // Denúncia duplicada falha com 409
      final dup = await vm.submitReport(
        targetType: 'ISSUE',
        targetId: 'issue-99',
        reason: 'SPAM',
      );
      expect(dup, isNull);
      expect(vm.error?.code, 'REPORT_ALREADY_OPEN');

      // Aluno NÃO pode carregar fila de moderação (403)
      await vm.loadModerationQueue();
      expect(vm.queueState.hasError, isTrue);
      expect(vm.error?.statusCode, 403);

      // Admin/Staff carrega fila, filtra e modera
      activeUser = _makeUser(id: 'adm-1', role: 'ADMIN', name: 'Admin');
      await vm.loadModerationQueue();
      expect(vm.queueState.isSuccess, isTrue);
      expect(vm.pendingCount, 1);

      await vm.setStatusFilter('OPEN');
      expect(vm.queueReports.length, 1);
      await vm.setTargetTypeFilter('USER');
      expect(vm.queueReports, isEmpty);
      await vm.clearFilters();
      expect(vm.queueReports.length, 1);

      final resolved = await vm.moderateReport(
        reportId: created!.id,
        status: 'RESOLVED',
        action: 'REMOVE_CONTENT',
        note: 'Removido pela moderação.',
      );
      expect(resolved?.status, 'RESOLVED');
      expect(moderatedCallbackItem?.actionTaken, 'REMOVE_CONTENT');
      expect(vm.pendingCount, 0);

      vm.clear();
      expect(vm.queueReports, isEmpty);
      vm.dispose();
    });
  });

  group('ModerationScreen RBAC & Routes', () {
    testWidgets('blocks STUDENT from viewing ModerationScreen', (tester) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(secureStorage: storage);
      await authRepo.login('aluno@ifpi.edu.br', '12345678');

      AppDependencies.initialize(
        AppDependencies.create(
          useRemoteApi: false,
          secureStorage: storage,
          authRepository: authRepo,
          reportRepository: InMemoryReportRepository(
            currentUserProvider: () => authRepo.currentUser,
          ),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: ModerationScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Acesso restrito a moderadores'), findsOneWidget);
      expect(find.text('Painel de Moderação'), findsNothing);
    });

    testWidgets('allows STAFF/ADMIN to open ModerationScreen and view reports', (tester) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(secureStorage: storage);
      await authRepo.loginAsSector('informatica@ifpi.edu.br', '1234');

      final now = DateTime.now();
      final reportRepo = InMemoryReportRepository(
        currentUserProvider: () => authRepo.currentUser,
        initialReports: [
          ReportModel(
            id: 'rep-seed-1',
            reporterId: 'stu-2',
            reporterName: 'João Silva',
            targetType: 'ISSUE',
            targetTypeLabel: 'Ocorrência',
            targetId: 'iss-1',
            reason: 'SPAM',
            reasonLabel: 'Spam ou propaganda',
            description: 'Postagem repetida várias vezes.',
            status: 'OPEN',
            statusLabel: 'Aberta',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      AppDependencies.initialize(
        AppDependencies.create(
          useRemoteApi: false,
          secureStorage: storage,
          authRepository: authRepo,
          reportRepository: reportRepo,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: ModerationScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Painel de Moderação'), findsOneWidget);
      expect(find.text('Spam ou propaganda'), findsOneWidget);
      expect(find.text('Moderar'), findsOneWidget);
    });

    test('AppRouter resolves moderation and myReports routes', () {
      final modRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: AppRoutes.moderation),
      );
      final mineRoute = AppRouter.onGenerateRoute(
        const RouteSettings(name: AppRoutes.myReports),
      );
      expect(modRoute, isA<MaterialPageRoute<dynamic>>());
      expect(mineRoute, isA<MaterialPageRoute<dynamic>>());
    });
  });
}
