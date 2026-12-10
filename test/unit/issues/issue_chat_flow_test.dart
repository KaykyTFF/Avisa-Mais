import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/data/models/comment_model.dart';
import 'package:a_plus/data/repositories/comment_repository.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/viewmodels/issue_chat_viewmodel.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingSendCommentRepo extends InMemoryCommentRepository {
  _FailingSendCommentRepo() : super(seedDefaults: false);

  @override
  Future<CommentModel> sendComment(String issueId, String content) async {
    throw AppException.unauthorized();
  }
}

void main() {
  group('IssueChatViewModel', () {
    test('loads, sends, ignores blank messages, and deletes comments', () async {
      final repo = InMemoryCommentRepository(seedDefaults: false);
      final vm = IssueChatViewModel(repository: repo);

      await vm.loadComments('issue-1');
      expect(vm.commentsFor('issue-1'), isEmpty);

      expect(await vm.sendComment('issue-1', '   '), isNull);
      final sent = await vm.sendComment('issue-1', 'Mensagem no chat real');
      expect(sent, isNotNull);
      expect(vm.commentsFor('issue-1'), hasLength(1));

      final removed = await vm.deleteComment('issue-1', sent!.id);
      expect(removed, isTrue);
      expect(vm.commentsFor('issue-1'), isEmpty);
      vm.dispose();
    });
  });

  group('IssueDetailScreen real chat flow', () {
    tearDown(AppDependencies.resetForTesting);

    testWidgets(
      'sends a chat message, shows it immediately, and deletes it after confirmation',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        AppDependencies.initialize(
          AppDependencies.create(
            secureStorage: InMemorySecureStorageService(),
            issueRepository: InMemoryIssueRepository(seedDefaults: true),
            commentRepository: InMemoryCommentRepository(
              seedDefaults: false,
              defaultAuthorId: 'usr_01',
              defaultUserName: 'Kayky Rocha',
            ),
            useRemoteApi: false,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: IssueDetailScreen(issueId: '1', isEmbedded: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chat da Ocorrência'), findsOneWidget);

        final inputFinder = find.widgetWithText(
          TextField,
          'Escreva uma mensagem no chat...',
        );
        await tester.ensureVisible(inputFinder);
        await tester.enterText(inputFinder, 'O projetor voltou a funcionar!');

        final sendButton = find.byIcon(Icons.send_rounded);
        await tester.ensureVisible(sendButton);
        await tester.tap(sendButton);
        await tester.pumpAndSettle();

        expect(find.text('O projetor voltou a funcionar!'), findsOneWidget);

        final deleteBtn = find.byTooltip('Excluir mensagem');
        await tester.ensureVisible(deleteBtn);
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(find.text('O projetor voltou a funcionar!'), findsNothing);
      },
    );

    testWidgets(
      'preserves typed text when sending comment fails',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        AppDependencies.initialize(
          AppDependencies.create(
            secureStorage: InMemorySecureStorageService(),
            issueRepository: InMemoryIssueRepository(seedDefaults: true),
            commentRepository: _FailingSendCommentRepo(),
            useRemoteApi: false,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: IssueDetailScreen(issueId: '1', isEmbedded: true),
          ),
        );
        await tester.pumpAndSettle();

        final inputFinder = find.widgetWithText(
          TextField,
          'Escreva uma mensagem no chat...',
        );
        await tester.ensureVisible(inputFinder);
        await tester.enterText(inputFinder, 'Texto que não deve se perder');

        final sendButton = find.byIcon(Icons.send_rounded);
        await tester.ensureVisible(sendButton);
        await tester.tap(sendButton);
        await tester.pumpAndSettle();

        expect(find.text('Texto que não deve se perder'), findsOneWidget);
      },
    );
  });
}
