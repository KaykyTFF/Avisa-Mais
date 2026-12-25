import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';
import '../issue_image_view.dart';

export 'issue_detail_info_card.dart';

class IssueDetailTopBar extends StatelessWidget {
  final VoidCallback onBack;
  final bool canManage;
  final bool isBusy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const IssueDetailTopBar({
    super.key,
    required this.onBack,
    this.canManage = false,
    this.isBusy = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Voltar',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textDark,
            size: 24,
          ),
          splashRadius: 22,
          onPressed: onBack,
        ),
        const Expanded(
          child: Text(
            'Ocorrência',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (canManage)
          PopupMenuButton<String>(
            tooltip: 'Opções da ocorrência',
            enabled: !isBusy,
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.textDark,
              size: 24,
            ),
            onSelected: (value) {
              if (value == 'edit') onEdit?.call();
              if (value == 'delete') onDelete?.call();
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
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
              PopupMenuItem<String>(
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
            ],
          )
        else
          const SizedBox(width: 48),
      ],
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
            child: IssueImageView(
              imageUrl: issue.imageUrl,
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
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              issue.title.toLowerCase().contains('datashow')
                  ? Icons.videocam_rounded
                  : (issue.title.toLowerCase().contains('ar condicionado')
                      ? Icons.ac_unit_rounded
                      : Icons.image_outlined),
              size: 68,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                issue.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
