import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/auth/views/login_screen.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/routes/app_routes.dart';
import 'package:a_plus/routes/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  testWidgets(
    'Sector manager logs in as Informática, sees sector header, adds room/sector and marks issue as done',
    (WidgetTester tester) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(
        secureStorage: storage,
        startAuthenticated: false,
      );
      final issueRepo = InMemoryIssueRepository(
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

      // Switch to Setor mode and sign in with "Informática" / "123456"
      await tester.tap(find.byKey(const Key('login_mode_sector')));
      await tester.pumpAndSettle();
      expect(find.text('Acesso do Setor'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Informática');
      await tester.enterText(find.byType(TextFormField).last, '123456');
      await tester.tap(find.text('Entrar como Setor'));
      await tester.pumpAndSettle();

      // Home header shows exact sector greeting requested
      expect(deps.authViewModel.currentUser?.isSectorManager, isTrue);
      expect(find.text('Informática'), findsOneWidget);
      expect(find.text('Seja bem-vindo ao Avisa+IFPI.'), findsOneWidget);

      // Open Sala/Setor manager and add a new room to the campus
      await tester.tap(find.byKey(const Key('feed_manage_sectors_button')));
      await tester.pumpAndSettle();
      expect(find.text('Salas e Setores'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('new_sector_name_input')),
        'Sala B-12 - Laboratório',
      );
      await tester.tap(find.byKey(const Key('add_sector_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Sala B-12 - Laboratório'), findsOneWidget);
      expect(
        deps.issueViewModel.sectors.any((s) => s.name == 'Sala B-12 - Laboratório'),
        isTrue,
      );

      // Close dialog and open a pending issue to mark it as done in one tap
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      final pending = deps.issueViewModel.allIssues.firstWhere(
        (i) => i.statusCode != 'RESOLVED' && !i.status.toLowerCase().startsWith('resolv'),
      );
      await tester.pumpWidget(
        MaterialApp(
          key: const Key('sector_issue_detail_app'),
          home: IssueDetailScreen(issueId: pending.id, isEmbedded: true),
        ),
      );
      await tester.pumpAndSettle();

      final markDoneBtn = find.byKey(const Key('mark_issue_done_button'));
      await tester.ensureVisible(markDoneBtn);
      await tester.pumpAndSettle();
      await tester.tap(markDoneBtn);
      await tester.pumpAndSettle();

      expect(deps.issueViewModel.getIssue(pending.id)?.statusCode, equals('RESOLVED'));
      expect(find.byKey(const Key('mark_issue_done_button')), findsNothing);
    },
  );
}
