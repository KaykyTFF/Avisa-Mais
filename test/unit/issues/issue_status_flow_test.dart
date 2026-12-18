import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/data/models/user_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/issues/widgets/detail/change_status_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RoleAuthRepository extends InMemoryAuthRepository {
  final UserModel _user;

  _RoleAuthRepository({
    required super.secureStorage,
    required this._user,
  });

  @override
  UserModel? get currentUser => _user;

  @override
  bool get isLoggedIn => true;
}

void main() {
  tearDown(AppDependencies.resetForTesting);

  group('Status change RBAC helper (canUserChangeIssueStatus)', () {
    const student = UserModel(
      id: 'u-student',
      name: 'Aluno',
      email: 'aluno@ifpi.edu.br',
      matricula: '20261111',
      campus: 'Campus Central',
      role: 'STUDENT',
    );
    const staff = UserModel(
      id: 'u-staff',
      name: 'Técnico',
      email: 'staff@ifpi.edu.br',
      matricula: '20260001',
      campus: 'Campus Central',
      role: 'STAFF',
    );
    const admin = UserModel(
      id: 'u-admin',
      name: 'Admin',
      email: 'admin@ifpi.edu.br',
      matricula: '20260000',
      campus: 'Campus Central',
      role: 'ADMIN',
    );

    test('allows only logged-in STAFF and ADMIN users', () {
      expect(canUserChangeIssueStatus(isLoggedIn: true, user: student), isFalse);
      expect(canUserChangeIssueStatus(isLoggedIn: true, user: staff), isTrue);
      expect(canUserChangeIssueStatus(isLoggedIn: true, user: admin), isTrue);
      expect(canUserChangeIssueStatus(isLoggedIn: false, user: admin), isFalse);
    });
  });

  group('IssueDetailScreen status change & timeline audit flow', () {
    testWidgets('staff advances status and reopens resolved issue with justification', (
      tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final authRepo = _RoleAuthRepository(
        secureStorage: storage,
        user: const UserModel(
          id: 'staff-1',
          name: 'Equipe Técnica IFPI',
          email: 'staff@ifpi.edu.br',
          matricula: '20260001',
          campus: 'Campus Central',
          role: 'STAFF',
        ),
      );
      final issueRepo = InMemoryIssueRepository(seedDefaults: false);

      final deps = AppDependencies.create(
        secureStorage: storage,
        authRepository: authRepo,
        issueRepository: issueRepo,
        useRemoteApi: false,
      );
      AppDependencies.initialize(deps);

      const issueId = 'iss-status-1';
      issueRepo.addIssue(
        const IssueModel(
          id: issueId,
          title: 'Bebedouro sem gelar',
          description: 'Corredor principal',
          location: 'Bloco A - Campus Central',
          status: 'Pendente',
          statusCode: 'PENDING',
          upvotes: 5,
          downvotes: 0,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: IssueDetailScreen(issueId: issueId, isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();

      // Abre modal de status e avança para Resolvido
      await tester.ensureVisible(find.text('Alterar status'));
      await tester.tap(find.text('Alterar status'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Resolvido'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Compressor substituído com sucesso.',
      );
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(deps.issueViewModel.getIssue(issueId)?.statusCode, equals('RESOLVED'));
      expect(find.text('Pendente → Resolvido'), findsOneWidget);
      expect(find.text('Compressor substituído com sucesso.'), findsOneWidget);

      // Reabre ocorrência resolvida: valida justificativa obrigatória
      await tester.ensureVisible(find.text('Alterar status'));
      await tester.tap(find.text('Alterar status'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('justificativa'), findsWidgets);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Voltou a apresentar vazamento.',
      );
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(deps.issueViewModel.getIssue(issueId)?.statusCode, equals('IN_PROGRESS'));
      expect(find.text('Resolvido → Em andamento'), findsOneWidget);
      expect(find.text('Voltou a apresentar vazamento.'), findsOneWidget);
    });
  });
}
