import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/report_model.dart';

/// Grade responsiva de métricas da fila de moderação.
class ModerationSummaryRow extends StatelessWidget {
  final ReportQueueSummaryModel summary;
  final String? activeStatus;
  final ValueChanged<String?> onSelectStatus;

  const ModerationSummaryRow({
    super.key,
    required this.summary,
    required this.activeStatus,
    required this.onSelectStatus,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MetricSpec(
        label: 'Abertas',
        value: summary.open,
        statusCode: 'OPEN',
        accent: AppColors.error,
        bg: const Color(0xFFFEF2F2),
      ),
      _MetricSpec(
        label: 'Em análise',
        value: summary.inReview,
        statusCode: 'IN_REVIEW',
        accent: AppColors.statusInProgress,
        bg: AppColors.statusInProgressBg,
      ),
      _MetricSpec(
        label: 'Resolvidas',
        value: summary.resolved,
        statusCode: 'RESOLVED',
        accent: AppColors.statusResolved,
        bg: AppColors.statusResolvedBg,
      ),
      _MetricSpec(
        label: 'Descartadas',
        value: summary.dismissed,
        statusCode: 'DISMISSED',
        accent: AppColors.textMuted,
        bg: AppColors.surfaceSubtle,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useFourColumns = constraints.maxWidth >= 460;
        const spacing = 10.0;
        final cols = useFourColumns ? 4 : 2;
        final itemWidth = (constraints.maxWidth - (spacing * (cols - 1))) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (spec) => SizedBox(
                  width: itemWidth,
                  child: _SummaryMetricTile(
                    spec: spec,
                    isSelected: activeStatus == spec.statusCode,
                    onTap: () => onSelectStatus(
                      activeStatus == spec.statusCode ? null : spec.statusCode,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _MetricSpec {
  final String label;
  final int value;
  final String statusCode;
  final Color accent;
  final Color bg;

  const _MetricSpec({
    required this.label,
    required this.value,
    required this.statusCode,
    required this.accent,
    required this.bg,
  });
}

class _SummaryMetricTile extends StatelessWidget {
  final _MetricSpec spec;
  final bool isSelected;
  final VoidCallback onTap;

  const _SummaryMetricTile({
    required this.spec,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${spec.label}: ${spec.value}',
      child: Material(
        color: isSelected ? spec.bg : AppColors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? spec.accent : AppColors.borderLight,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${spec.value}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: spec.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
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
