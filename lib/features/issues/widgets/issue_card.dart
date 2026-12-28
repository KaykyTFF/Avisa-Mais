import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/issue_model.dart';
import 'issue_image_view.dart';

class IssueCard extends StatelessWidget {
  final IssueModel issue;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final VoidCallback? onTap;
  final bool isVoting;
  final bool canVote;

  const IssueCard({
    super.key,
    required this.issue,
    required this.onUpvote,
    required this.onDownvote,
    this.onTap,
    this.isVoting = false,
    this.canVote = true,
  });

  String _formatLocation(String raw) {
    return raw
        .split('/')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final isResolved = issue.status.toLowerCase().startsWith('resolv');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.045),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
          border: Border.all(color: AppColors.borderLight, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _IssueAvatar(imageUrl: issue.imageUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatLocation(issue.location),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            children: [
                              _VotePill(
                                icon: Icons.arrow_upward_rounded,
                                count: issue.upvotes,
                                isActive: canVote && issue.userUpvoted,
                                activeBg: AppColors.voteUpBgActive,
                                activeForeground: AppColors.voteUpFg,
                                semanticLabel: 'Apoiar ocorrência',
                                onTap: (!canVote || isVoting) ? null : onUpvote,
                              ),
                              _VotePill(
                                icon: Icons.arrow_downward_rounded,
                                count: issue.downvotes,
                                isActive: canVote && issue.userDownvoted,
                                activeBg: AppColors.voteDownBgActive,
                                activeForeground: AppColors.voteDownFg,
                                semanticLabel: 'Discordar da ocorrência',
                                onTap: (!canVote || isVoting) ? null : onDownvote,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isResolved
                                ? AppColors.statusResolved
                                : AppColors.primaryYellow,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                          ),
                          child: Text(
                            issue.status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IssueAvatar extends StatelessWidget {
  final String? imageUrl;

  const _IssueAvatar({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    const fallback = Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 24,
        color: AppColors.textLight,
      ),
    );

    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: ClipOval(
        child: IssueImageView(
          imageUrl: imageUrl,
          fallback: fallback,
        ),
      ),
    );
  }
}

class _VotePill extends StatelessWidget {
  final IconData icon;
  final int count;
  final bool isActive;
  final Color activeBg;
  final Color activeForeground;
  final String semanticLabel;
  final VoidCallback? onTap;

  const _VotePill({
    required this.icon,
    required this.count,
    required this.isActive,
    required this.activeBg,
    required this.activeForeground,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isActive ? activeForeground : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: isActive,
      label: '$semanticLabel ($count)',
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
                width: 1,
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
    );
  }
}
