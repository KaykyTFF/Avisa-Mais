import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/models/notification_model.dart';
import 'package:a_plus/data/repositories/auth_repository.dart';
import 'package:a_plus/data/repositories/notification_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/notifications/viewmodels/notifications_viewmodel.dart';
import 'package:a_plus/features/settings/views/settings_screen.dart';
import 'package:a_plus/routes/app_router.dart';
import 'package:a_plus/routes/home_screen.dart';
import 'package:a_plus/widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppDependencies.resetForTesting);

  group('NotificationsViewModel', () {
    test('loads, filters unread, marks single and marks all as read', () async {
      final repo = InMemoryNotificationRepository();
      final vm = NotificationsViewModel(repository: repo);

      await vm.loadNotifications();
      expect(vm.notifications.length, equals(3));
      expect(vm.unreadCount, equals(2));

      await vm.setUnreadOnly(true);
      expect(vm.unreadOnly, isTrue);
      expect(vm.notifications.length, equals(2));

      final marked = await vm.markAsRead('notif_1');
      expect(marked, isTrue);
      expect(vm.unreadCount, equals(1));
      expect(vm.notifications.length, equals(1));

      final markedAll = await vm.markAllAsRead();
      expect(markedAll, isTrue);
      expect(vm.unreadCount, equals(0));
      expect(vm.notifications, isEmpty);

      await vm.setUnreadOnly(false);
      expect(vm.notifications.length, equals(3));
      expect(vm.notifications.every((n) => n.isRead), isTrue);

      vm.dispose();
    });
  });

  group('Notifications Header & Bottom Nav Settings Flow', () {
    testWidgets(
      'uses white top-right bell for Notifications and Settings gear in bottom nav bar',
      (WidgetTester tester) async {
        final storage = InMemorySecureStorageService();
        final authRepo = InMemoryAuthRepository(
          secureStorage: storage,
          startAuthenticated: true,
        );
        final notifRepo = InMemoryNotificationRepository(
          seedItems: [
            NotificationModel(
              id: 'n1',
              type: 'STATUS_CHANGED',
              title: 'Status da ocorrência atualizado',
              message: 'Datashow quebrado mudou para Resolvido.',
              issueId: '1',
              isRead: false,
              createdAt: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
            ),
            NotificationModel(
              id: 'n2',
              type: 'NEW_COMMENT',
              title: 'Novo comentário na sua ocorrência',
              message: 'Equipe TI: Já estamos verificando!',
              issueId: '1',
              isRead: false,
              createdAt: DateTime.now().toUtc().subtract(const Duration(minutes: 2)),
            ),
          ],
        );

        final deps = AppDependencies.create(
          secureStorage: storage,
          authRepository: authRepo,
          notificationRepository: notifRepo,
        );
        AppDependencies.initialize(deps);

        await tester.pumpWidget(
          const MaterialApp(
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Bottom nav bar displays Settings gear and no Notifications bell
        final navBarFinder = find.byType(AppBottomNavBar);
        expect(navBarFinder, findsOneWidget);
        expect(
          find.descendant(of: navBarFinder, matching: find.byTooltip('Configurações')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBarFinder, matching: find.byTooltip('Notificações')),
          findsNothing,
        );

        // Top-right hero notification button renders white bell icon
        final topBellFinder = find.byKey(const Key('feed_notifications_button'));
        expect(topBellFinder, findsOneWidget);
        final bellIcon = tester.widget<Icon>(
          find.descendant(
            of: topBellFinder,
            matching: find.byIcon(Icons.notifications_none_rounded),
          ),
        );
        expect(bellIcon.color, equals(Colors.white));

        // Open Notifications via top-right bell -> single shared pinned hero header
        await tester.tap(topBellFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('shared_hero_header')), findsOneWidget);
        expect(find.text('Notificações'), findsOneWidget);
        expect(find.text('Status da ocorrência atualizado'), findsOneWidget);
        expect(find.text('Marcar todas'), findsOneWidget);

        // Tap first unread notification -> marks as read and opens IssueDetailScreen
        await tester.tap(find.text('Status da ocorrência atualizado'));
        await tester.pumpAndSettle();

        expect(find.byType(IssueDetailScreen), findsOneWidget);
        expect(find.byKey(const Key('shared_hero_header')), findsOneWidget);
        expect(deps.notificationsViewModel.unreadCount, equals(1));

        // Return Home, reopen Notifications via top bell, and mark all read
        await tester.tap(
          find.descendant(of: navBarFinder, matching: find.byTooltip('Início')),
        );
        await tester.pumpAndSettle();
        await tester.tap(topBellFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Marcar todas'));
        await tester.pumpAndSettle();
        expect(deps.notificationsViewModel.unreadCount, equals(0));

        // Open Settings directly from bottom nav bar and verify shared hero header
        await tester.tap(
          find.descendant(of: navBarFinder, matching: find.byTooltip('Configurações')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byKey(const Key('shared_hero_header')), findsOneWidget);

        // Open Profile and Create tabs and verify the same single shared hero header
        await tester.tap(
          find.descendant(of: navBarFinder, matching: find.byTooltip('Perfil')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('shared_hero_header')), findsOneWidget);

        await tester.tap(
          find.descendant(of: navBarFinder, matching: find.byIcon(Icons.add_rounded)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('shared_hero_header')), findsOneWidget);
      },
    );
  });
}
