import '../../../core/errors/app_exception.dart';
import '../../../data/repositories/issue_repository.dart';
import '../../../data/repositories/vote_repository.dart';

/// Coordena atualização otimista, bloqueio de clique duplicado e rollback
/// de votos (`PUT`/`DELETE /api/v1/issues/{id}/vote`) para o [IssueViewModel].
class IssueVoteSyncCoordinator {
  final IssueRepository _repository;
  final VoteRepository? _voteRepository;
  final Set<String> _inFlightIds = <String>{};

  IssueVoteSyncCoordinator({
    required this._repository,
    this._voteRepository,
  });

  bool isVoting(String id) => _inFlightIds.contains(id);

  Future<bool> syncVote({
    required String id,
    required bool isUpvote,
    required void Function() onStateChanged,
    required void Function(AppException? error) onErrorChanged,
  }) async {
    if (_inFlightIds.contains(id)) return false;
    final previous = _repository.getIssueById(id);
    if (previous == null) return false;

    final removing = isUpvote ? previous.userUpvoted : previous.userDownvoted;
    onErrorChanged(null);
    isUpvote ? _repository.toggleUpvote(id) : _repository.toggleDownvote(id);

    final voteRepo = _voteRepository;
    if (voteRepo == null) {
      onStateChanged();
      return true;
    }

    _inFlightIds.add(id);
    onStateChanged();
    try {
      final result = removing
          ? await voteRepo.removeVote(id)
          : await voteRepo.castVote(
              id,
              isUpvote ? VoteDirection.up : VoteDirection.down,
            );
      final current = _repository.getIssueById(id) ?? previous;
      _repository.replaceIssue(
        current.copyWith(
          upvotes: result.upvotes,
          downvotes: result.downvotes,
          userUpvoted: result.userUpvoted,
          userDownvoted: result.userDownvoted,
        ),
      );
      _inFlightIds.remove(id);
      onStateChanged();
      return true;
    } catch (error) {
      _inFlightIds.remove(id);
      _repository.replaceIssue(previous);
      onErrorChanged(AppException.fromError(error));
      onStateChanged();
      return false;
    }
  }
}
