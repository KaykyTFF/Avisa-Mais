import 'dart:async';

import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/data/models/issue_vote_model.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/repositories/vote_repository.dart';
import 'package:a_plus/features/issues/viewmodels/issue_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

class _ControlledVoteRepository implements VoteRepository {
  int castCalls = 0;
  int removeCalls = 0;
  VoteDirection? lastDirection;
  Completer<IssueVoteResultModel>? castCompleter;
  Completer<IssueVoteResultModel>? removeCompleter;

  @override
  Future<IssueVoteResultModel> castVote(
    String issueId,
    VoteDirection direction,
  ) {
    castCalls += 1;
    lastDirection = direction;
    return castCompleter!.future;
  }

  @override
  Future<IssueVoteResultModel> removeVote(String issueId) {
    removeCalls += 1;
    return removeCompleter!.future;
  }
}

void main() {
  group('IssueViewModel remote voting flow', () {
    test(
      'applies optimistic upvote, blocks concurrent clicks, and reconciles with server',
      () async {
        final issueRepo = InMemoryIssueRepository();
        final voteRepo = _ControlledVoteRepository();
        final vm = IssueViewModel(
          repository: issueRepo,
          voteRepository: voteRepo,
        );
        final issue = vm.issues.first;
        final initialUpvotes = issue.upvotes;

        voteRepo.castCompleter = Completer<IssueVoteResultModel>();

        final firstFuture = vm.submitUpvote(issue.id);
        expect(vm.isVoting(issue.id), isTrue);
        expect(vm.getIssue(issue.id)!.userUpvoted, isTrue);
        expect(vm.getIssue(issue.id)!.upvotes, equals(initialUpvotes + 1));

        // Clique duplicado enquanto a requisição está em voo é bloqueado.
        final duplicateOk = await vm.submitUpvote(issue.id);
        expect(duplicateOk, isFalse);
        expect(voteRepo.castCalls, equals(1));

        // Servidor devolve contagem autoritativa (ex: outro usuário também votou).
        voteRepo.castCompleter!.complete(
          IssueVoteResultModel(
            issueId: issue.id,
            upvotes: initialUpvotes + 2,
            downvotes: issue.downvotes,
            score: (initialUpvotes + 2) - issue.downvotes,
            userVote: 'UP',
            userUpvoted: true,
            userDownvoted: false,
          ),
        );

        expect(await firstFuture, isTrue);
        expect(vm.isVoting(issue.id), isFalse);
        expect(voteRepo.lastDirection, equals(VoteDirection.up));
        expect(vm.getIssue(issue.id)!.upvotes, equals(initialUpvotes + 2));
        expect(vm.getIssue(issue.id)!.userUpvoted, isTrue);

        // Clicar novamente no upvote envia DELETE para remover o voto.
        voteRepo.removeCompleter = Completer<IssueVoteResultModel>()
          ..complete(
            IssueVoteResultModel(
              issueId: issue.id,
              upvotes: initialUpvotes + 1,
              downvotes: issue.downvotes,
              score: (initialUpvotes + 1) - issue.downvotes,
              userVote: null,
              userUpvoted: false,
              userDownvoted: false,
            ),
          );
        expect(await vm.submitUpvote(issue.id), isTrue);
        expect(voteRepo.removeCalls, equals(1));
        expect(vm.getIssue(issue.id)!.userUpvoted, isFalse);
        expect(vm.getIssue(issue.id)!.upvotes, equals(initialUpvotes + 1));

        vm.dispose();
      },
    );

    test('rolls back optimistic vote and exposes error when API fails', () async {
      final issueRepo = InMemoryIssueRepository();
      final voteRepo = _ControlledVoteRepository();
      final vm = IssueViewModel(
        repository: issueRepo,
        voteRepository: voteRepo,
      );
      final issue = vm.issues.first;
      final initialDownvotes = issue.downvotes;

      voteRepo.castCompleter = Completer<IssueVoteResultModel>()
        ..completeError(AppException.unauthorized());

      final ok = await vm.submitDownvote(issue.id);
      expect(ok, isFalse);
      expect(vm.isVoting(issue.id), isFalse);
      expect(vm.getIssue(issue.id)!.userDownvoted, isFalse);
      expect(vm.getIssue(issue.id)!.downvotes, equals(initialDownvotes));
      expect(vm.error?.isUnauthorized, isTrue);
      expect(vm.errorMessage, isNotEmpty);

      vm.dispose();
    });
  });
}
