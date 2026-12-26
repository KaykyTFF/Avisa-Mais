import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';

/// Chips horizontais de filtro rápido com contadores e cabeçalho da seção de ocorrências.
class FeedQuickFilters extends StatelessWidget {
  final FeedStatusFilter selectedStatus;
  final int totalCount;
  final int pendingCount;
  final int resolvedCount;
  final ValueChanged<FeedStatusFilter> onStatusChanged;
  final VoidCallback? onViewAll;

  const FeedQuickFilters({
    super.key,
    required this.selectedStatus,
    required this.totalCount,
    required this.pendingCount,
    required this.resolvedCount,
    required this.onStatusChanged,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _QuickStatusPill(
                label: 'Todos ($totalCount)',
                isSelected: selectedStatus == FeedStatusFilter.all,
                onTap: () => onStatusChanged(FeedStatusFilter.all),
              ),
              const SizedBox(width: AppSpacing.xs),
              _QuickStatusPill(
                label: 'Pendentes ($pendingCount)',
                isSelected: selectedStatus == FeedStatusFilter.pending,
                onTap: () => onStatusChanged(FeedStatusFilter.pending),
              ),
              const SizedBox(width: AppSpacing.xs),
              _QuickStatusPill(
                label: 'Resolvidos ($resolvedCount)',
                isSelected: selectedStatus == FeedStatusFilter.resolved,
                onTap: () => onStatusChanged(FeedStatusFilter.resolved),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                'Ocorrências Recentes',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                ),
                child: const Text(
                  'Ver todas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _QuickStatusPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickStatusPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryYellow
                : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryYellow
                  : AppColors.borderLight,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.textYellowLink,
            ),
          ),
        ),
      ),
    );
  }
}
