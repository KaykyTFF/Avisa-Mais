import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/issue_model.dart';

class IssueDetailVoteBar extends StatelessWidget {
  final IssueModel issue;
  final int commentsCount;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final bool isVoting;
  final bool canVote;

  const IssueDetailVoteBar({
    super.key,
    required this.issue,
    required this.commentsCount,
    required this.onUpvote,
    required this.onDownvote,
    this.isVoting = false,
    this.canVote = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _DetailVotePill(
          tooltip: canVote ? 'Upvote' : 'Setores não podem votar',
          icon: Icons.arrow_upward_rounded,
          count: issue.upvotes,
          isActive: canVote && issue.userUpvoted,
          activeBg: AppColors.voteUpBgActive,
          activeForeground: AppColors.voteUp,
          onTap: (!canVote || isVoting) ? null : onUpvote,
        ),
        const SizedBox(width: AppSpacing.xs),
        _DetailVotePill(
          tooltip: canVote ? 'Downvote' : 'Setores não podem votar',
          icon: Icons.arrow_downward_rounded,
          count: issue.downvotes,
          isActive: canVote && issue.userDownvoted,
          activeBg: AppColors.voteDownBgActive,
          activeForeground: AppColors.voteDown,
          onTap: (!canVote || isVoting) ? null : onDownvote,
        ),
        const SizedBox(width: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.mode_comment_outlined,
                size: 13.5,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                '$commentsCount',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Tooltip(
          message: 'Compartilhar',
          child: Material(
            color: AppColors.inputBackground,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Link da ocorrência copiado!'),
                    duration: Duration(milliseconds: 1500),
                  ),
                );
              },
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderLight),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.share_outlined,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailVotePill extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final int count;
  final bool isActive;
  final Color activeBg;
  final Color activeForeground;
  final VoidCallback? onTap;

  const _DetailVotePill({
    required this.tooltip,
    required this.icon,
    required this.count,
    required this.isActive,
    required this.activeBg,
    required this.activeForeground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isActive ? activeForeground : AppColors.textMuted;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: isActive,
        label: '$tooltip ($count)',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isActive ? activeBg : AppColors.inputBackground,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: isActive
                      ? activeForeground.withValues(alpha: 0.45)
                      : AppColors.borderLight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 13.5, color: fgColor),
                  const SizedBox(width: 4),
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
