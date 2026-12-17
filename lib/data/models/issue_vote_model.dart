/// Resposta padronizada de `PUT`/`DELETE /api/v1/issues/{issueId}/vote`.
class IssueVoteResultModel {
  final String issueId;
  final int upvotes;
  final int downvotes;
  final int score;
  final String? userVote;
  final bool userUpvoted;
  final bool userDownvoted;

  const IssueVoteResultModel({
    required this.issueId,
    required this.upvotes,
    required this.downvotes,
    required this.score,
    this.userVote,
    required this.userUpvoted,
    required this.userDownvoted,
  });

  factory IssueVoteResultModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'issueId': final String issueId,
        'upvotes': final int upvotes,
        'downvotes': final int downvotes,
      } =>
        IssueVoteResultModel(
          issueId: issueId,
          upvotes: upvotes,
          downvotes: downvotes,
          score: json['score'] is int ? json['score'] as int : upvotes - downvotes,
          userVote: json['userVote'] as String?,
          userUpvoted: json['userUpvoted'] as bool? ?? json['userVote'] == 'UP',
          userDownvoted:
              json['userDownvoted'] as bool? ?? json['userVote'] == 'DOWN',
        ),
      _ => throw const FormatException('Invalid IssueVoteResult JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'issueId': issueId,
      'upvotes': upvotes,
      'downvotes': downvotes,
      'score': score,
      if (userVote != null) 'userVote': userVote,
      'userUpvoted': userUpvoted,
      'userDownvoted': userDownvoted,
    };
  }
}
