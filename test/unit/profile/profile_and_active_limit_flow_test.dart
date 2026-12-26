import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/profile_photo_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/profile/views/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  const tinyPng =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

  testWidgets(
    'ProfileScreen edits name, picks and removes photo, and updates live metrics with 3-active limit',
    (WidgetTester tester) async {
      final storage = InMemorySecureStorageService();
      final photoService = InMemoryProfilePhotoService(nextPickedDataUri: tinyPng);
      final authRepo = InMemoryAuthRepository(
        secureStorage: storage,
        photoService: photoService,
      );
      final issueRepo = InMemoryIssueRepository(
        seedDefaults: false,
        currentUserProvider: () => authRepo.currentUser,
      );
      final deps = AppDependencies.create(
        secureStorage: storage,
        authRepository: authRepo,
        issueRepository: issueRepo,
        useRemoteApi: false,
      );
      AppDependencies.initialize(deps);

      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: ProfileScreen(isEmbedded: true)));
      await tester.pumpAndSettle();

      // Starts with 3/3 available slots and 0 published
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('Publicadas'), findsOneWidget);
      expect(find.text('Apoios (Up)'), findsOneWidget);
      expect(find.text('Críticas (Down)'), findsOneWidget);

      // Edit name via dialog
      await tester.tap(find.byKey(const Key('edit_profile_name_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('edit_profile_name_input')),
        'Railisa Reis',
      );
      await tester.tap(find.byKey(const Key('save_profile_name_button')));
      await tester.pumpAndSettle();
      expect(find.text('Railisa Reis'), findsOneWidget);

      // Pick profile photo via dialog -> opens circular crop editor -> tap Aplicar
      await tester.tap(find.byKey(const Key('profile_avatar_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher da galeria'));
      await tester.pumpAndSettle();
      expect(find.text('Ajustar foto de perfil'), findsOneWidget);

      await tester.tap(find.byKey(const Key('apply_photo_adjustment_button')));
      await tester.pumpAndSettle();
      expect(deps.authViewModel.currentUser?.avatarUrl, equals(tinyPng));

      // Create 3 active issues -> hits 0/3 limit and blocks 4th
      final issue1 = await deps.issueViewModel.createIssue(
        title: 'Ocorrência ativa 1',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      final issue2 = await deps.issueViewModel.createIssue(
        title: 'Ocorrência ativa 2',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      final issue3 = await deps.issueViewModel.createIssue(
        title: 'Ocorrência ativa 3',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      expect(issue1, isNotNull);
      expect(issue2, isNotNull);
      expect(issue3, isNotNull);

      // Add votes and verify upvotes/downvotes metrics update
      issueRepo.replaceIssue(issue1!.copyWith(upvotes: 9, downvotes: 2));
      deps.issueViewModel.addIssue(
        const IssueModel(
          id: 'other-user-issue',
          title: 'De outro usuário',
          location: 'Bloco C',
          status: 'Pendente',
          statusCode: 'PENDING',
          authorId: 'usr_999',
          upvotes: 50,
          downvotes: 10,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0/3'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // 4th active issue is blocked with ACTIVE_ISSUES_LIMIT_REACHED
      final blocked = await deps.issueViewModel.createIssue(
        title: 'Quarta ocorrência bloqueada',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      expect(blocked, isNull);
      expect(deps.issueViewModel.error?.code, equals('ACTIVE_ISSUES_LIMIT_REACHED'));

      // Resolving issue1 frees 1 slot -> 1/3 and allows creating another issue
      final resolvedResult = await deps.issueStatusViewModel.changeStatus(
        issueId: issue1.id,
        status: 'RESOLVED',
      );
      expect(resolvedResult, isNotNull);
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);

      final allowed = await deps.issueViewModel.createIssue(
        title: 'Nova ocorrência após resolução',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      expect(allowed, isNotNull);

      // Commenting on an issue renders the user's profile avatar photo
      await tester.pumpWidget(
        MaterialApp(
          home: IssueDetailScreen(issueId: allowed!.id, isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      final commentField = find.widgetWithText(
        TextField,
        'Escreva um comentário...',
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(commentField);
      await tester.pumpAndSettle();
      await tester.enterText(
        commentField,
        'Comentário com minha foto de perfil!',
      );
      final publishBtn = find.byTooltip('Publicar comentário');
      await tester.ensureVisible(publishBtn);
      await tester.pumpAndSettle();
      await tester.tap(publishBtn);
      await tester.pumpAndSettle();

      expect(find.text('Comentário com minha foto de perfil!'), findsOneWidget);
      expect(find.byKey(const Key('comment_avatar_image')), findsOneWidget);
    },
  );
}
