import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/report_model.dart';

/// Card visual de uma denúncia na fila de moderação ou em "Minhas Denúncias".
class ReportModerationCard extends StatelessWidget {
  final ReportModel report;
  final bool showModeratorActions;
  final bool isBusy;
  final VoidCallback? onOpenIssue;
  final VoidCallback? onModerate;

  const ReportModerationCard({
    super.key,
    required this.report,
    this.showModeratorActions = true,
    this.isBusy = false,
    this.onOpenIssue,
    this.onModerate,
  });

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusBg) = _statusStyle(report.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _BadgeChip(
                label: report.statusLabel,
                fg: statusColor,
                bg: statusBg,
              ),
              _BadgeChip(
                label: report.targetTypeLabel,
                fg: AppColors.textWarmBrown,
                bg: AppColors.primaryYellowSoft,
              ),
              Text(
                _formatDate(report.createdAt),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            report.reasonLabel,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          if (report.description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              report.description.trim(),
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textMuted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Denunciante: ${report.reporterName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          if (report.moderatorName != null || report.moderationNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ação: ${report.actionTakenLabel}'
                    '${report.moderatorName != null ? ' — por ${report.moderatorName}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  if (report.moderationNote.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      report.moderationNote,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (onOpenIssue != null ||
              (showModeratorActions && !report.isClosed && onModerate != null)) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onOpenIssue != null && report.targetType == 'ISSUE')
                  OutlinedButton(
                    onPressed: isBusy ? null : onOpenIssue,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Ver ocorrência'),
                  ),
                if (showModeratorActions && !report.isClosed && onModerate != null)
                  ElevatedButton(
                    key: Key('moderate_report_btn_${report.id}'),
                    onPressed: isBusy ? null : onModerate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryYellow,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Moderar'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static (Color, Color) _statusStyle(String status) => switch (status) {
        'OPEN' => (AppColors.error, const Color(0xFFFEF2F2)),
        'IN_REVIEW' => (AppColors.statusInProgress, AppColors.statusInProgressBg),
        'RESOLVED' => (AppColors.statusResolved, AppColors.statusResolvedBg),
        _ => (AppColors.textMuted, AppColors.surfaceSubtle),
      };

  static String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} $h:$min';
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;

  const _BadgeChip({
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
