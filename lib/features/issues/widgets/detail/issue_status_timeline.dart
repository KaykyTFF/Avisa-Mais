import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_history_model.dart';

class IssueStatusTimeline extends StatelessWidget {
  final List<IssueStatusHistoryModel> entries;
  final bool canChangeStatus;
  final bool isOtherSectorReadOnly;
  final bool isResolved;
  final bool isUpdatingStatus;
  final VoidCallback? onChangeStatus;
  final VoidCallback? onMarkAsDone;

  const IssueStatusTimeline({
    super.key,
    required this.entries,
    this.canChangeStatus = false,
    this.isOtherSectorReadOnly = false,
    this.isResolved = false,
    this.isUpdatingStatus = false,
    this.onChangeStatus,
    this.onMarkAsDone,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty && !canChangeStatus && !isOtherSectorReadOnly) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 18,
                color: AppColors.textYellowLink,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Histórico de Status',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (canChangeStatus && onChangeStatus != null)
                TextButton.icon(
                  onPressed: isUpdatingStatus ? null : onChangeStatus,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textWarmBrown,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.sync_alt_rounded, size: 16),
                  label: const Text(
                    'Alterar status',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
          if (isOtherSectorReadOnly && !canChangeStatus) ...[
            const SizedBox(height: 8),
            const Text(
              'Ocorrência de outro setor — somente visualização.',
              key: Key('other_sector_readonly_note'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
          if (canChangeStatus && !isResolved && onMarkAsDone != null) ...[
            const SizedBox(height: 10),
            ElevatedButton.icon(
              key: const Key('mark_issue_done_button'),
              onPressed: isUpdatingStatus ? null : onMarkAsDone,
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                isUpdatingStatus ? 'Concluindo...' : 'Marcar como feita',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusResolved,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < entries.length; i++)
              _TimelineRow(
                entry: entries[i],
                isLast: i == entries.length - 1,
              ),
          ],
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final IssueStatusHistoryModel entry;
  final bool isLast;

  const _TimelineRow({required this.entry, required this.isLast});

  Color _dotColor() {
    return switch (entry.toStatus.toUpperCase()) {
      'RESOLVED' => AppColors.statusResolved,
      'IN_PROGRESS' => AppColors.statusInProgress,
      _ => AppColors.primaryYellow,
    };
  }

  String _formatDateTime(DateTime raw) {
    final dt = raw.toLocal();
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy às $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    final color = _dotColor();
    final transition = entry.fromStatusLabel != null
        ? '${entry.fromStatusLabel} → ${entry.toStatusLabel}'
        : entry.toStatusLabel;

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 10,
            top: 18,
            bottom: 0,
            child: Container(
              width: 2,
              color: Colors.grey.shade300,
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      transition,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.changedByName} • ${_formatDateTime(entry.createdAt)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (entry.note.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.note.trim(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF4B5563),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
