import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/data/models/user_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/issues/widgets/detail/edit_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  group('Issue edit & delete permissions (canUserManageIssue)', () {
    const student = UserModel(
      id: 'user-author',
      name: 'Aluno Autor',
      email: 'autor@ifpi.edu.br',
      matricula: '20261001',
      campus: 'Campus Teresina Central',
      role: 'STUDENT',
    );
    const otherStudent = UserModel(
      id: 'user-other',
      name: 'Outro Aluno',
      email: 'outro@ifpi.edu.br',
      matricula: '20261002',
      campus: 'Campus Teresina Central',
      role: 'STUDENT',
    );
    const staff = UserModel(
      id: 'user-staff',
      name: 'Equipe TI',
      email: 'staff@ifpi.edu.br',
      matricula: '20260001',
      campus: 'Campus Teresina Central',
      role: 'STAFF',
    );

    const pendingIssue = IssueModel(
      id: 'iss-1',
      title: 'Ventilador quebrado',
      location: 'Setor TI',
      status: 'Pendente',
      statusCode: 'PENDING',
      authorId: 'user-author',
      upvotes: 1,
      downvotes: 0,
    );
    const inProgressIssue = IssueModel(
      id: 'iss-2',
      title: 'Ar condicionado pingando',
      location: 'Setor TI',
      status: 'Em andamento',
      statusCode: 'IN_PROGRESS',
      authorId: 'user-author',
      upvotes: 3,
      downvotes: 0,
    );

    test('allows author only when PENDING, and STAFF/ADMIN in any status', () {
      expect(
        canUserManageIssue(pendingIssue, isLoggedIn: true, user: student),
        isTrue,
      );
      expect(
        canUserManageIssue(inProgressIssue, isLoggedIn: true, user: student),
        isFalse,
      );
      expect(
        canUserManageIssue(pendingIssue, isLoggedIn: true, user: otherStudent),
        isFalse,
      );
      expect(
        canUserManageIssue(inProgressIssue, isLoggedIn: true, user: staff),
        isTrue,
      );
      expect(
        canUserManageIssue(pendingIssue, isLoggedIn: false, user: student),
        isFalse,
      );
    });
  });

  group('IssueDetailScreen edit & soft delete flow', () {
    testWidgets('author edits pending issue and deletes it after confirmation', (
      tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(secureStorage: storage);
      final issueRepo = InMemoryIssueRepository(seedDefaults: false);

      final deps = AppDependencies.create(
        secureStorage: storage,
        authRepository: authRepo,
        issueRepository: issueRepo,
        useRemoteApi: false,
      );
      AppDependencies.initialize(deps);

      await deps.authViewModel.login('adm@adm.com', '1234');
      final loggedUser = deps.authViewModel.currentUser!;

      const issueId = 'iss-editable-1';
      issueRepo.addIssue(
        IssueModel(
          id: issueId,
          title: 'Lâmpada queimada',
          description: 'Corredor do bloco A',
          location: 'Setor Informática - Campus Teresina Central',
          campusId: 'c1',
          sectorId: 'c1_s2',
          authorId: loggedUser.id,
          authorName: loggedUser.name,
          status: 'Pendente',
          statusCode: 'PENDING',
          upvotes: 2,
          downvotes: 0,
        ),
      );

      var backCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          home: IssueDetailScreen(
            issueId: issueId,
            isEmbedded: true,
            onBack: () => backCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Abre menu de opções e edita a ocorrência
      await tester.tap(find.byTooltip('Opções da ocorrência'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar ocorrência'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título'),
        'Lâmpada queimada atualizada',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text('Lâmpada queimada atualizada'), findsWidgets);
      expect(
        deps.issueViewModel.getIssue(issueId)?.title,
        equals('Lâmpada queimada atualizada'),
      );

      // Abre menu novamente e exclui após confirmação
      await tester.tap(find.byTooltip('Opções da ocorrência'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir ocorrência'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await tester.pumpAndSettle();

      expect(backCalled, isTrue);
      expect(deps.issueViewModel.getIssue(issueId), isNull);
    });
  });
}
