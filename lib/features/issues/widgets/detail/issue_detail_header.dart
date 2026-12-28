import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';
import 'issue_detail_photo_carousel.dart';

export 'issue_detail_info_card.dart';

class IssueDetailOptionsMenu extends StatelessWidget {
  final bool isBusy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReportIssue;
  final VoidCallback? onReportAuthor;

  const IssueDetailOptionsMenu({
    super.key,
    this.isBusy = false,
    this.onEdit,
    this.onDelete,
    this.onReportIssue,
    this.onReportAuthor,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key('issue_detail_options_menu'),
      tooltip: 'Opções da ocorrência',
      enabled: !isBusy,
      icon: const Icon(
        Icons.more_vert_rounded,
        color: AppColors.textDark,
        size: 22,
      ),
      onSelected: (value) {
        if (value == 'edit') onEdit?.call();
        if (value == 'delete') onDelete?.call();
        if (value == 'report_issue') onReportIssue?.call();
        if (value == 'report') onReportAuthor?.call();
      },
      itemBuilder: (_) => [
        if (onEdit != null)
          const PopupMenuItem<String>(
            value: 'edit',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_outlined, size: 18),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Editar ocorrência',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        if (onDelete != null)
          const PopupMenuItem<String>(
            value: 'delete',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: Colors.redAccent,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Excluir ocorrência',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ),
        if (onReportIssue != null)
          const PopupMenuItem<String>(
            key: Key('menu_report_issue'),
            value: 'report_issue',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.outlined_flag_rounded, size: 18, color: AppColors.error),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Denunciar ocorrência',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        if (onReportAuthor != null)
          const PopupMenuItem<String>(
            key: Key('menu_report_issue_author'),
            value: 'report',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.flag_outlined,
                  size: 18,
                  color: AppColors.error,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Denunciar perfil do autor',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class IssueDetailContentCard extends StatelessWidget {
  final Widget? titleRow;
  final bool isLoading;
  final List<Widget> children;

  const IssueDetailContentCard({
    super.key,
    this.titleRow,
    required this.isLoading,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (titleRow != null) ...[
                titleRow!,
                const SizedBox(height: 10),
              ],
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(
                          color: AppColors.primaryYellow,
                          minHeight: 2.5,
                        ),
                      ),
                    ...children,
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

class IssueDetailPhoto extends StatelessWidget {
  final IssueModel issue;

  const IssueDetailPhoto({super.key, required this.issue});

  @override
  Widget build(BuildContext context) {
    final lower = issue.status.toLowerCase();
    final isResolved = lower.startsWith('resolv');
    final isInProgress = lower.contains('andamento');
    final statusColor = isResolved
        ? AppColors.statusResolved
        : (isInProgress ? AppColors.statusInProgress : AppColors.statusPending);
    final statusBgColor = isResolved
        ? AppColors.statusResolvedBg
        : (isInProgress
            ? AppColors.statusInProgressBg
            : AppColors.statusPendingBg);
    final statusIcon = isResolved
        ? Icons.check_circle_rounded
        : (isInProgress ? Icons.autorenew_rounded : Icons.schedule_rounded);

    return Container(
      height: 210,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderLight, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: IssueDetailPhotoCarousel(
              images: issue.galleryImages,
              fallback: _buildFallbackPlaceholder(),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusBgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: statusColor),
                  const SizedBox(width: 5),
                  Text(
                    issue.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackPlaceholder() {
    return Container(
      color: AppColors.surfaceSubtle,
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 46,
          color: AppColors.textLight,
        ),
      ),
    );
  }
}
