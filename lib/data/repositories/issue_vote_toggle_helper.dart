import '../models/issue_model.dart';

/// Aplica alternância otimista local de upvote/downvote sobre uma [IssueModel].
IssueModel applyLocalVoteToggle(IssueModel item, {required bool upvote}) {
  if (upvote) {
    if (item.userUpvoted) {
      return item.copyWith(upvotes: item.upvotes - 1, userUpvoted: false);
    }
    return item.copyWith(
      upvotes: item.upvotes + 1,
      userUpvoted: true,
      downvotes: item.userDownvoted ? item.downvotes - 1 : item.downvotes,
      userDownvoted: false,
    );
  }
  if (item.userDownvoted) {
    return item.copyWith(downvotes: item.downvotes - 1, userDownvoted: false);
  }
  return item.copyWith(
    downvotes: item.downvotes + 1,
    userDownvoted: true,
    upvotes: item.userUpvoted ? item.upvotes - 1 : item.upvotes,
    userUpvoted: false,
  );
}
