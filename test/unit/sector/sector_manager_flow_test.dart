import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/local_data_store_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/auth/views/login_screen.dart';
import 'package:a_plus/features/issues/views/create_issue_screen.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/profile/views/profile_screen.dart';
import 'package:a_plus/features/settings/views/settings_screen.dart';
import 'package:a_plus/routes/app_routes.dart';
import 'package:a_plus/routes/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  testWidgets(
    'Sector mode enforces own-sector resolution, no voting, no issue creation, nav creates sector, delete and report user',
    (WidgetTester tester) async {
      final storage = InMemorySecureStorageService();
      final localStore = InMemoryLocalDataStoreService();
      final authRepo = InMemoryAuthRepository(
        secureStorage: storage,
        localStore: localStore,
        startAuthenticated: false,
      );
      final issueRepo = InMemoryIssueRepository(
        localStore: localStore,
        currentUserProvider: () => authRepo.currentUser,
        seedDefaults: false,
      );
      final deps = AppDependencies.create(
        secureStorage: storage,
        localDataStore: localStore,
        authRepository: authRepo,
        issueRepository: issueRepo,
        useRemoteApi: false,
      );
      AppDependencies.initialize(deps);

      // Seed one issue for Informática (own sector) and one for Manutenção (other sector)
      issueRepo.addIssue(
        const IssueModel(
          id: 'iss_info',
          title: 'Projetor sem sinal',
          description: 'Sala Lab 1',
          location: 'Informática - Campus Paulistana',
          campusId: 'c1',
          sectorId: 'c1_s1',
          sectorName: 'Informática',
          authorId: 'usr_01',
          authorName: 'Kayky Rocha',
          status: 'Pendente',
          statusCode: 'PENDING',
          upvotes: 2,
          downvotes: 0,
        ),
      );
      issueRepo.addIssue(
        const IssueModel(
          id: 'iss_manut',
          title: 'Torneira vazando',
          description: 'Banheiro bloco B',
          location: 'Manutenção - Campus Paulistana',
          campusId: 'c1',
          sectorId: 'c1_s7',
          sectorName: 'Manutenção',
          authorId: 'u_01',
          authorName: 'Kayky Rocha',
          status: 'Pendente',
          statusCode: 'PENDING',
          upvotes: 3,
          downvotes: 1,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRoutes.home: (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              return HomeScreen(userName: args is String ? args : 'Usuário');
            },
          },
          home: const LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Login as Informática sector manager
      await tester.tap(find.byKey(const Key('login_mode_sector')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Informática');
      await tester.enterText(find.byType(TextFormField).last, '1234');
      await tester.tap(find.text('Entrar como Setor'));
      await tester.pumpAndSettle();

      expect(deps.authViewModel.currentUser?.isSectorManager, isTrue);
      expect(find.text('Informática'), findsOneWidget);
      expect(find.text('Seja bem-vindo ao Avisa+IFPI.'), findsOneWidget);

      // 2. Center nav button creates a campus sector instead of an issue
      await tester.tap(find.byKey(const Key('nav_create_sector_button')));
      await tester.pumpAndSettle();
      expect(find.text('Salas e Setores'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('new_sector_name_input')),
        'Sala B-12 - Laboratório',
      );
      await tester.tap(find.byKey(const Key('add_sector_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Sala B-12 - Laboratório'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 3. Sector cannot create occurrences (blocked in repo and CreateIssueScreen)
      final blockedCreate = await deps.issueViewModel.createIssue(
        title: 'Tentativa setor',
        campusId: 'c1',
        sectorId: 'c1_s1',
      );
      expect(blockedCreate, isNull);
      expect(deps.issueViewModel.error?.code, equals('SECTOR_CANNOT_CREATE_ISSUE'));

      await tester.pumpWidget(
        const MaterialApp(
          key: Key('sector_create_app'),
          home: CreateIssueScreen(isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sector_create_issue_blocked')), findsOneWidget);

      // 4. Other sector issue: visible, cannot vote, cannot mark as resolved
      await tester.pumpWidget(
        const MaterialApp(
          key: Key('other_sector_detail'),
          home: IssueDetailScreen(issueId: 'iss_manut', isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('other_sector_readonly_note')), findsOneWidget);
      expect(find.byKey(const Key('mark_issue_done_button')), findsNothing);

      // Voting in sector mode does not change counts
      await deps.issueViewModel.submitUpvote('iss_manut');
      expect(deps.issueViewModel.getIssue('iss_manut')?.upvotes, equals(3));

      // 5. Own sector issue: can comment (shows verified badge) and mark as resolved
      await tester.pumpWidget(
        const MaterialApp(
          key: Key('own_sector_detail'),
          home: IssueDetailScreen(issueId: 'iss_info', isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      final sectorComment = await deps.issueChatViewModel.sendComment(
        'iss_info',
        'Equipe de Informática verificando o projetor.',
      );
      await tester.pumpAndSettle();
      expect(sectorComment, isNotNull);
      expect(
        find.byKey(Key('comment_verified_badge_${sectorComment!.id}')),
        findsOneWidget,
      );
      final markDoneBtn = find.byKey(const Key('mark_issue_done_button'));
      await tester.ensureVisible(markDoneBtn);
      await tester.pumpAndSettle();
      await tester.tap(markDoneBtn);
      await tester.pumpAndSettle();
      expect(deps.issueViewModel.getIssue('iss_info')?.statusCode, equals('RESOLVED'));

      // 6. Report student author from options menu -> auto-excludes user
      final optionsMenu = find.byKey(const Key('issue_detail_options_menu'));
      await tester.ensureVisible(optionsMenu);
      await tester.pumpAndSettle();
      await tester.tap(optionsMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu_report_issue_author')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_report_user_button')));
      await tester.pumpAndSettle();

      // 7. Delete resolved issue
      await tester.ensureVisible(optionsMenu);
      await tester.pumpAndSettle();
      await tester.tap(optionsMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir ocorrência'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await tester.pumpAndSettle();
      expect(deps.issueViewModel.getIssue('iss_info'), isNull);

      // 8. Sector profile shows Publicadas (1), Resolvidos (0), Pendentes (1), Excluídos (1)
      await tester.pumpWidget(
        const MaterialApp(
          key: Key('sector_profile_app'),
          home: ProfileScreen(isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Publicadas'), findsOneWidget);
      expect(find.text('Resolvidos'), findsOneWidget);
      expect(find.text('Pendentes'), findsOneWidget);
      expect(find.text('Excluídos'), findsOneWidget);
      expect(find.byKey(const Key('profile_deleted_metric')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('profile_deleted_metric')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('profile_pending_metric')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('profile_resolved_metric')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );

      // Verified badge appears next to sector name; editing name & photo are disabled
      expect(find.byKey(const Key('sector_verified_badge')), findsOneWidget);
      expect(find.byKey(const Key('edit_profile_name_button')), findsNothing);
      expect(find.byKey(const Key('profile_avatar_button')), findsNothing);
      expect(find.byIcon(Icons.add_a_photo_rounded), findsNothing);
      expect(
        await deps.authViewModel.updateProfile(name: 'Outro Nome'),
        isFalse,
      );
      expect(deps.authViewModel.error?.code, equals('SECTOR_PROFILE_READONLY'));

      // 9. Settings hides suspend & delete account for sectors and blocks both actions
      await tester.pumpWidget(
        const MaterialApp(
          key: Key('sector_settings_app'),
          home: SettingsScreen(isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_logout_button')), findsOneWidget);
      expect(find.byKey(const Key('settings_suspend_account_button')), findsNothing);
      expect(find.byKey(const Key('settings_delete_account_button')), findsNothing);
      expect(await deps.authViewModel.suspendAccount(), isFalse);
      expect(deps.authViewModel.error?.code, equals('SECTOR_ACCOUNT_PROTECTED'));
      expect(await deps.authViewModel.deleteAccount(), isFalse);
      expect(deps.authViewModel.error?.code, equals('SECTOR_ACCOUNT_PROTECTED'));

      // Banned student can no longer log in
      await deps.authViewModel.logout();
      final bannedLoginOk = await deps.authViewModel.login('adm@adm.com', '1234');
      expect(bannedLoginOk, isFalse);
      expect(deps.authViewModel.error?.code, equals('ACCOUNT_REMOVED'));
    },
  );
}
