import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';

/// Exibe chips removíveis resumindo os filtros ativos quando o dropdown está fechado.
class FeedActiveFiltersBar extends StatelessWidget {
  final FeedStatusFilter selectedStatus;
  final String? selectedSector;
  final FeedSortOrder selectedSort;
  final VoidCallback onClearStatus;
  final VoidCallback onClearSector;
  final VoidCallback onClearSort;

  const FeedActiveFiltersBar({
    super.key,
    required this.selectedStatus,
    required this.selectedSector,
    required this.selectedSort,
    required this.onClearStatus,
    required this.onClearSector,
    required this.onClearSort,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        if (selectedStatus != FeedStatusFilter.all)
          _RemovableFilterTag(
            label: 'Status: ${selectedStatus.label}',
            onRemove: onClearStatus,
          ),
        if (selectedSector != null)
          _RemovableFilterTag(
            label: 'Setor: $selectedSector',
            onRemove: onClearSector,
          ),
        if (selectedSort != FeedSortOrder.recent)
          _RemovableFilterTag(
            label: selectedSort.label,
            onRemove: onClearSort,
          ),
      ],
    );
  }
}

class _RemovableFilterTag extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableFilterTag({
    required this.label,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remover filtro $label',
      child: InkWell(
        onTap: onRemove,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.statusPendingBg,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.primaryYellow.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryYellowDark,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.close_rounded,
                size: 15,
                color: AppColors.primaryYellowDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
