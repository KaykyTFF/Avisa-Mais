import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';

/// Painel expansível compacto e discreto de filtros (Status, Setor e Ordenação).
class FeedFilterDropdown extends StatelessWidget {
  final bool isExpanded;
  final FeedStatusFilter selectedStatus;
  final int totalCount;
  final int pendingCount;
  final int resolvedCount;
  final String? selectedSector;
  final FeedSortOrder selectedSort;
  final List<String> availableSectors;
  final bool hasActiveFilters;
  final ValueChanged<FeedStatusFilter> onStatusChanged;
  final ValueChanged<String?> onSectorChanged;
  final ValueChanged<FeedSortOrder> onSortChanged;
  final VoidCallback onClearFilters;

  const FeedFilterDropdown({
    super.key,
    required this.isExpanded,
    required this.selectedStatus,
    required this.totalCount,
    required this.pendingCount,
    required this.resolvedCount,
    required this.selectedSector,
    required this.selectedSort,
    required this.availableSectors,
    required this.hasActiveFilters,
    required this.onStatusChanged,
    required this.onSectorChanged,
    required this.onSortChanged,
    required this.onClearFilters,
  });

  String _statusLabel(FeedStatusFilter status) => switch (status) {
        FeedStatusFilter.all => 'Todos ($totalCount)',
        FeedStatusFilter.pending => 'Pendentes ($pendingCount)',
        FeedStatusFilter.resolved => 'Resolvidos ($resolvedCount)',
      };

  @override
  Widget build(BuildContext context) {
    final effectiveSector =
        selectedSector != null && availableSectors.contains(selectedSector)
            ? selectedSector
            : null;

    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 200),
      sizeCurve: Curves.easeOutCubic,
      crossFadeState:
          isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
      firstChild: Container(
        margin: const EdgeInsets.only(top: AppSpacing.xs),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (var i = 0; i < FeedStatusFilter.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _StatusFilterChip(
                      label: _statusLabel(FeedStatusFilter.values[i]),
                      isSelected: selectedStatus == FeedStatusFilter.values[i],
                      onTap: () => onStatusChanged(FeedStatusFilter.values[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _CompactDropdown<String?>(
                    key: const Key('feed_sector_dropdown'),
                    label: 'Setor',
                    value: effectiveSector,
                    semanticLabel: 'Filtrar por setor',
                    prefixIcon: Icons.location_on_outlined,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Todos', overflow: TextOverflow.ellipsis),
                      ),
                      ...availableSectors.map(
                        (sector) => DropdownMenuItem<String?>(
                          value: sector,
                          child: Text(sector, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: onSectorChanged,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _CompactDropdown<FeedSortOrder>(
                    key: const Key('feed_sort_dropdown'),
                    label: 'Ordenar por',
                    value: selectedSort,
                    semanticLabel: 'Ordenar ocorrências',
                    prefixIcon: Icons.swap_vert_rounded,
                    items: FeedSortOrder.values
                        .map(
                          (order) => DropdownMenuItem<FeedSortOrder>(
                            value: order,
                            child: Text(
                              order.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) onSortChanged(value);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      secondChild: const SizedBox.shrink(),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Filtros',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
        if (hasActiveFilters)
          InkWell(
            onTap: onClearFilters,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                'Limpar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textYellowLink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusFilterChip({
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
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryYellow
                : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryYellow
                  : AppColors.borderLight,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final String semanticLabel;
  final IconData prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _CompactDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.semanticLabel,
    required this.prefixIcon,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textLight,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: semanticLabel,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                Icon(prefixIcon, size: 15, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<T>(
                      value: value,
                      isExpanded: true,
                      isDense: true,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      dropdownColor: AppColors.cardBackground,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      items: items,
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
