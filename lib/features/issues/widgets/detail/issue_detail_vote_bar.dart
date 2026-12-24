import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';

class IssueDetailVoteBar extends StatelessWidget {
  final IssueModel issue;
  final int commentsCount;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final bool isVoting;

  const IssueDetailVoteBar({
    super.key,
    required this.issue,
    required this.commentsCount,
    required this.onUpvote,
    required this.onDownvote,
    this.isVoting = false,
  });

  @override
  Widget build(BuildContext context) {
    final netScore = issue.upvotes - issue.downvotes;
    final votePillBg = issue.userUpvoted
        ? AppColors.voteUpBg
        : (issue.userDownvoted
            ? AppColors.voteDownBg
            : AppColors.surfaceSubtle);
    final votePillBorder = issue.userUpvoted
        ? AppColors.voteUp.withValues(alpha: 0.35)
        : (issue.userDownvoted
            ? AppColors.voteDown.withValues(alpha: 0.35)
            : AppColors.borderLight);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: votePillBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: votePillBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Upvote',
                  splashRadius: 20,
                  icon: Icon(
                    Icons.arrow_upward_rounded,
                    size: 22,
                    color: issue.userUpvoted
                        ? AppColors.voteUp
                        : AppColors.textMuted,
                  ),
                  onPressed: isVoting ? null : onUpvote,
                ),
                Text(
                  '$netScore',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: issue.userUpvoted
                        ? AppColors.voteUp
                        : (issue.userDownvoted
                            ? AppColors.voteDown
                            : AppColors.textDark),
                  ),
                ),
                IconButton(
                  tooltip: 'Downvote',
                  splashRadius: 20,
                  icon: Icon(
                    Icons.arrow_downward_rounded,
                    size: 22,
                    color: issue.userDownvoted
                        ? AppColors.voteDown
                        : AppColors.textMuted,
                  ),
                  onPressed: isVoting ? null : onDownvote,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.mode_comment_outlined,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$commentsCount',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: IconButton(
              tooltip: 'Compartilhar',
              splashRadius: 20,
              icon: const Icon(
                Icons.share_outlined,
                size: 20,
                color: AppColors.textMuted,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Link da ocorrência copiado!'),
                    duration: Duration(milliseconds: 1500),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
