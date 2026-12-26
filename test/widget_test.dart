import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/core/errors/error_feedback.dart';
import 'package:a_plus/core/theme/app_colors.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/auth/views/login_screen.dart';
import 'package:a_plus/features/auth/widgets/social_auth_buttons.dart';
import 'package:a_plus/features/issues/viewmodels/issue_viewmodel.dart';
import 'package:a_plus/features/issues/widgets/feed/issues_feed_view.dart';
import 'package:a_plus/features/issues/widgets/issue_card.dart';
import 'package:a_plus/features/profile/views/profile_screen.dart';
import 'package:a_plus/widgets/app_header_bar.dart';
import 'package:a_plus/widgets/app_primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AppDependencies.initialize(
      AppDependencies.create(
        secureStorage: InMemorySecureStorageService(),
      ),
    );
  });

  tearDown(AppDependencies.resetForTesting);

  group('Widget Smoke Tests', () {
    testWidgets('Login screen renders expected fields and actions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      expect(find.text('Entrar'), findsWidgets);
      expect(find.text('E-mail'), findsOneWidget);
      expect(find.text('Senha'), findsOneWidget);
      expect(find.text('Acessar como Convidado'), findsOneWidget);
    });

    testWidgets('ErrorFeedback displays safe user-friendly message in SnackBar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ErrorFeedback.showSnackBar(
                  context,
                  AppException.sessionExpired(),
                ),
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();

      expect(find.text('Sua sessão expirou. Faça login novamente.'), findsOneWidget);
    });

    testWidgets('AppPrimaryButton renders with white text and handles interactions', (
      WidgetTester tester,
    ) async {
      var pressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppPrimaryButton(
              text: 'Entrar',
              onPressed: () => pressed = true,
            ),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.text('Entrar'));
      expect(textWidget.style?.color, equals(Colors.white));

      await tester.tap(find.text('Entrar'));
      await tester.pump();
      expect(pressed, isTrue);
    });

    testWidgets('SocialAuthButtons renders Google and Facebook and omits Apple', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SocialAuthButtons(),
          ),
        ),
      );

      expect(find.byIcon(Icons.apple), findsNothing);
      expect(find.byIcon(Icons.facebook), findsOneWidget);
    });

    testWidgets('AppHeaderBar renders logo tinted with login primary yellow', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: AppHeaderBar(),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.color, equals(AppColors.primaryYellow));
      expect(image.colorBlendMode, equals(BlendMode.srcIn));
    });

    testWidgets('IssuesFeedView opens filter dropdown and filters issues', (
      WidgetTester tester,
    ) async {
      final repo = InMemoryIssueRepository();
      final viewModel = IssueViewModel(repository: repo);
      final searchController = TextEditingController();
      addTearDown(() {
        searchController.dispose();
        viewModel.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssuesFeedView(
              userName: 'Teste',
              viewModel: viewModel,
              searchController: searchController,
              onOpenIssue: (_) {},
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('feed_notifications_button')), findsOneWidget);
      expect(find.byIcon(Icons.account_circle_outlined), findsNothing);
      expect(find.text('Ocorrências Recentes'), findsOneWidget);
      expect(find.text('Datashow quebrado'), findsOneWidget);

      await tester.tap(find.byKey(const Key('feed_filter_button')));
      await tester.pumpAndSettle();

      expect(find.text('Filtros'), findsOneWidget);
      expect(find.text('Em andamento'), findsNothing);
      expect(find.text('Todos (${repo.totalCount})'), findsOneWidget);
      final selectedChipText = tester.widget<Text>(
        find.text('Todos (${repo.totalCount})'),
      );
      expect(selectedChipText.style?.color, equals(Colors.white));
      final unselectedChipText = tester.widget<Text>(
        find.text('Pendentes (${viewModel.pendingCount})'),
      );
      expect(
        unselectedChipText.style?.color,
        equals(AppColors.textDark),
      );
      expect(find.byKey(const Key('feed_sector_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('feed_sort_dropdown')), findsOneWidget);

      await tester.tap(find.text('Resolvidos (${viewModel.resolvedCount})'));
      await tester.pumpAndSettle();

      expect(viewModel.statusFilter, equals(FeedStatusFilter.resolved));
      expect(viewModel.issues.every((i) => i.status == 'Resolvido'), isTrue);

      await tester.tap(find.text('Limpar'));
      await tester.pumpAndSettle();

      expect(viewModel.hasActiveFilters, isFalse);
      expect(viewModel.issues.length, equals(repo.totalCount));

      await tester.tap(find.byKey(const Key('feed_filter_button')));
      await tester.pumpAndSettle();

      expect(find.text('Datashow quebrado'), findsOneWidget);

      // Scroll down -> greeting disappears while header & search bar stay pinned and rise up
      expect(find.text('Olá, Teste!'), findsOneWidget);
      final initialSearchTop =
          tester.getTopLeft(find.byKey(const Key('feed_search_bar'))).dy;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
      await tester.pumpAndSettle();

      final collapsedSearchTop =
          tester.getTopLeft(find.byKey(const Key('feed_search_bar'))).dy;
      expect(collapsedSearchTop, lessThan(initialSearchTop));
      expect(find.byKey(const Key('feed_notifications_button')), findsOneWidget);
      expect(find.byKey(const Key('feed_search_bar')), findsOneWidget);
      expect(find.text('Olá, Teste!'), findsNothing);
    });

    testWidgets('IssueCard shows gray votes when unvoted and colored when voted', (
      WidgetTester tester,
    ) async {
      const baseIssue = IssueModel(
        id: 'v1',
        title: 'Lâmpada piscando',
        location: 'Lab 3 / Eletrotécnica',
        status: 'Pendente',
        upvotes: 4,
        downvotes: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueCard(
              issue: baseIssue,
              onUpvote: () {},
              onDownvote: () {},
            ),
          ),
        ),
      );

      expect(
        find.byIcon(Icons.image_not_supported_outlined),
        findsOneWidget,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_upward_rounded)).color,
        equals(AppColors.textMuted),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_downward_rounded)).color,
        equals(AppColors.textMuted),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueCard(
              issue: baseIssue.copyWith(userUpvoted: true),
              onUpvote: () {},
              onDownvote: () {},
            ),
          ),
        ),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_upward_rounded)).color,
        equals(AppColors.voteUpFg),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_downward_rounded)).color,
        equals(AppColors.textMuted),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueCard(
              issue: baseIssue.copyWith(userDownvoted: true),
              onUpvote: () {},
              onDownvote: () {},
            ),
          ),
        ),
      );
      expect(
        find.byIcon(Icons.image_not_supported_outlined),
        findsOneWidget,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_upward_rounded)).color,
        equals(AppColors.textMuted),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_downward_rounded)).color,
        equals(AppColors.voteDownFg),
      );
    });

    testWidgets('ProfileScreen syncs reactively with logged-in user and profile edits', (
      WidgetTester tester,
    ) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(
        secureStorage: storage,
        startAuthenticated: false,
      );
      final deps = AppDependencies.create(
        secureStorage: storage,
        authRepository: authRepo,
      );
      AppDependencies.initialize(deps);

      await deps.authViewModel.login('josimar@ifpi.edu.br', 'StrongPass#2026');
      await deps.authViewModel.updateProfile(
        name: 'Josimar Filho',
        matricula: '20261111',
        campus: 'Campus Teresina Central',
      );

      await tester.pumpWidget(
        const MaterialApp(home: ProfileScreen(isEmbedded: true)),
      );

      expect(find.text('Josimar Filho'), findsOneWidget);
      expect(find.text('josimar@ifpi.edu.br'), findsOneWidget);
      expect(find.text('Campus Teresina Central'), findsOneWidget);
      expect(find.text('Matrícula: 20261111'), findsOneWidget);

      await deps.authViewModel.updateProfile(name: 'Josimar Backend');
      await tester.pump();

      expect(find.text('Josimar Backend'), findsOneWidget);
    });
  });

  group('Repository & ViewModel Smoke Tests', () {
    test('InMemoryIssueRepository initializes with default issues', () {
      final repo = InMemoryIssueRepository();
      expect(repo.getIssues().isNotEmpty, isTrue);
    });

    test('IssueViewModel handles adding issues and voting with explicit DI', () {
      final repo = InMemoryIssueRepository();
      final viewModel = IssueViewModel(repository: repo);
      final initialCount = viewModel.totalCount;

      const newIssue = IssueModel(
        id: 'test_1',
        title: 'Teste de Lâmpada',
        location: 'Sala 1',
        status: 'Pendente',
        upvotes: 0,
        downvotes: 0,
      );

      viewModel.addIssue(newIssue);
      expect(viewModel.totalCount, equals(initialCount + 1));

      viewModel.toggleUpvote('test_1');
      final issue = viewModel.issues.firstWhere((e) => e.id == 'test_1');
      expect(issue.upvotes, equals(1));
      expect(issue.userUpvoted, isTrue);
      viewModel.dispose();
    });
  });
}
