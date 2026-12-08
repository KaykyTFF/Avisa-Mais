import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/issue_model.dart';

class IssueCard extends StatelessWidget {
  final IssueModel issue;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final VoidCallback? onTap;

  const IssueCard({
    super.key,
    required this.issue,
    required this.onUpvote,
    required this.onDownvote,
    this.onTap,
  });

  String _formatLocation(String raw) {
    return raw
        .split('/')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' • ');
  }

  IconData _resolveCategoryIcon(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('datashow') || lower.contains('projetor')) {
      return Icons.videocam_outlined;
    }
    if (lower.contains('ar condicionado') ||
        lower.contains('ar-condicionado') ||
        lower.contains('climatiza')) {
      return Icons.ac_unit_rounded;
    }
    if (lower.contains('chão') ||
        lower.contains('sujo') ||
        lower.contains('limpeza')) {
      return Icons.cleaning_services_outlined;
    }
    if (lower.contains('lâmpada') ||
        lower.contains('lampada') ||
        lower.contains('luz')) {
      return Icons.lightbulb_outline_rounded;
    }
    if (lower.contains('tomada') || lower.contains('energia')) {
      return Icons.power_outlined;
    }
    return Icons.report_problem_outlined;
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
              _IssueAvatar(
                imageUrl: issue.imageUrl,
                fallbackIcon: _resolveCategoryIcon(issue.title),
              ),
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
                                isActive: issue.userUpvoted,
                                activeBg: AppColors.voteUpBgActive,
                                inactiveBg: AppColors.voteUpBg,
                                borderColor: AppColors.voteUpBorder,
                                foregroundColor: AppColors.voteUpFg,
                                semanticLabel: 'Apoiar ocorrência',
                                onTap: onUpvote,
                              ),
                              _VotePill(
                                icon: Icons.arrow_downward_rounded,
                                count: issue.downvotes,
                                isActive: issue.userDownvoted,
                                activeBg: AppColors.voteDownBgActive,
                                inactiveBg: AppColors.voteDownBg,
                                borderColor: AppColors.voteDownBorder,
                                foregroundColor: AppColors.voteDownFg,
                                semanticLabel: 'Discordar da ocorrência',
                                onTap: onDownvote,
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
  final IconData fallbackIcon;

  const _IssueAvatar({
    required this.imageUrl,
    required this.fallbackIcon,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: hasImage
          ? ClipOval(
              child: Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    fallbackIcon,
                    size: 26,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          : Center(
              child: Icon(
                fallbackIcon,
                size: 26,
                color: AppColors.textDark.withValues(alpha: 0.72),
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
  final Color inactiveBg;
  final Color borderColor;
  final Color foregroundColor;
  final String semanticLabel;
  final VoidCallback onTap;

  const _VotePill({
    required this.icon,
    required this.count,
    required this.isActive,
    required this.activeBg,
    required this.inactiveBg,
    required this.borderColor,
    required this.foregroundColor,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
              color: isActive ? activeBg : inactiveBg,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(
                color: isActive
                    ? foregroundColor.withValues(alpha: 0.45)
                    : borderColor,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13.5, color: foregroundColor),
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                    color: foregroundColor,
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
