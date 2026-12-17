import '../models/issue_vote_model.dart';

/// Direção suportada para votação em ocorrências.
enum VoteDirection {
  up('UP'),
  down('DOWN');

  final String apiValue;
  const VoteDirection(this.apiValue);
}

/// Contrato do repositório de votação idempotente em ocorrências.
abstract interface class VoteRepository {
  Future<IssueVoteResultModel> castVote(String issueId, VoteDirection direction);
  Future<IssueVoteResultModel> removeVote(String issueId);
}
