import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/settings/views/settings_screen.dart';
import 'package:a_plus/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  Widget buildApp() => MaterialApp(
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Tela Login')),
        },
        home: const SettingsScreen(isEmbedded: true),
      );

  testWidgets(
    'renders solid logout, suspend and delete buttons and suspends account after confirmation',
    (WidgetTester tester) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(secureStorage: storage);
      AppDependencies.initialize(
        AppDependencies.create(
          secureStorage: storage,
          authRepository: authRepo,
          useRemoteApi: false,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      final logoutBtn = find.byKey(const Key('settings_logout_button'));
      final suspendBtn = find.byKey(const Key('settings_suspend_account_button'));
      final deleteBtn = find.byKey(const Key('settings_delete_account_button'));

      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();

      expect(logoutBtn, findsOneWidget);
      expect(suspendBtn, findsOneWidget);
      expect(deleteBtn, findsOneWidget);

      await tester.tap(suspendBtn);
      await tester.pumpAndSettle();
      expect(find.text('Suspender conta'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_suspend_account_button')));
      await tester.pumpAndSettle();

      expect(AppDependencies.instance.authViewModel.isLoggedIn, isFalse);
      expect(find.text('Tela Login'), findsOneWidget);
    },
  );

  testWidgets(
    'deletes account after confirmation and redirects to login',
    (WidgetTester tester) async {
      final storage = InMemorySecureStorageService();
      final authRepo = InMemoryAuthRepository(secureStorage: storage);
      AppDependencies.initialize(
        AppDependencies.create(
          secureStorage: storage,
          authRepository: authRepo,
          useRemoteApi: false,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(const Key('settings_delete_account_button'));
      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();

      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(find.text('Excluir conta'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_delete_account_button')));
      await tester.pumpAndSettle();

      expect(AppDependencies.instance.authViewModel.isLoggedIn, isFalse);
      expect(find.text('Tela Login'), findsOneWidget);
    },
  );
}
