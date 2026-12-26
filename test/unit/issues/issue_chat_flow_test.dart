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
              seedDefaults: true,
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

        expect(find.text('Comentários'), findsOneWidget);
        expect(find.text('2 comentários'), findsOneWidget);
        expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
        expect(find.text('Oficial'), findsNothing);
        expect(find.textContaining('Respondendo a Suporte TI IFPI'), findsOneWidget);

        // Clica em "Responder" no primeiro comentário (estilo Twitter)
        final firstReplyBtn = find.text('Responder').first;
        await tester.ensureVisible(firstReplyBtn);
        await tester.tap(firstReplyBtn);
        await tester.pumpAndSettle();

        final inputFinder = find.widgetWithText(
          TextField,
          'Responder a Suporte TI IFPI...',
        );
        await tester.ensureVisible(inputFinder);
        await tester.enterText(inputFinder, 'O projetor voltou a funcionar!');

        final sendButton = find.byIcon(Icons.send_rounded);
        await tester.ensureVisible(sendButton);
        await tester.tap(sendButton);
        await tester.pumpAndSettle();

        expect(find.text('O projetor voltou a funcionar!'), findsOneWidget);
        expect(find.text('3 comentários'), findsOneWidget);
        expect(find.textContaining('Respondendo a Suporte TI IFPI'), findsNWidgets(2));

        final deleteBtn = find.byTooltip('Excluir comentário');
        await tester.ensureVisible(deleteBtn);
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(find.text('O projetor voltou a funcionar!'), findsNothing);
        expect(find.text('2 comentários'), findsOneWidget);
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
          'Escreva um comentário...',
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
