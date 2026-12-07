import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';

/// Painel expansível (dropdown) de filtros do feed principal de ocorrências.
/// Permite filtrar por status, setor e ordenação de forma acessível e responsiva.
class FeedFilterDropdown extends StatelessWidget {
  final bool isExpanded;
  final FeedStatusFilter selectedStatus;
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
    required this.selectedSector,
    required this.selectedSort,
    required this.availableSectors,
    required this.hasActiveFilters,
    required this.onStatusChanged,
    required this.onSectorChanged,
    required this.onSortChanged,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveSector =
        selectedSector != null && availableSectors.contains(selectedSector)
        ? selectedSector
        : null;

    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 220),
      sizeCurve: Curves.easeOutCubic,
      crossFadeState: isExpanded
          ? CrossFadeState.showFirst
          : CrossFadeState.showSecond,
      firstChild: Container(
        margin: const EdgeInsets.only(top: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: AppSpacing.sm),
            const _SectionLabel('Status'),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (var i = 0; i < FeedStatusFilter.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _StatusFilterChip(
                      status: FeedStatusFilter.values[i],
                      isSelected: selectedStatus == FeedStatusFilter.values[i],
                      onTap: () => onStatusChanged(FeedStatusFilter.values[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _SectionLabel('Setor'),
            const SizedBox(height: AppSpacing.xs),
            _StyledDropdown<String?>(
              key: const Key('feed_sector_dropdown'),
              value: effectiveSector,
              semanticLabel: 'Filtrar por setor',
              prefixIcon: Icons.location_on_outlined,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'Todos os setores',
                    overflow: TextOverflow.ellipsis,
                  ),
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
            const SizedBox(height: AppSpacing.md),
            const _SectionLabel('Ordenar por'),
            const SizedBox(height: AppSpacing.xs),
            _StyledDropdown<FeedSortOrder>(
              key: const Key('feed_sort_dropdown'),
              value: selectedSort,
              semanticLabel: 'Ordenar ocorrências',
              prefixIcon: Icons.swap_vert_rounded,
              items: FeedSortOrder.values
                  .map(
                    (order) => DropdownMenuItem<FeedSortOrder>(
                      value: order,
                      child: Text(order.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                if (value != null) onSortChanged(value);
              },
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
        const Icon(
          Icons.filter_list_rounded,
          size: 18,
          color: AppColors.primaryYellowDark,
        ),
        const SizedBox(width: AppSpacing.xs),
        const Expanded(
          child: Text(
            'Filtros',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        if (hasActiveFilters)
          TextButton.icon(
            onPressed: onClearFilters,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryYellowDark,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Limpar',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final FeedStatusFilter status;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusFilterChip({
    required this.status,
    required this.isSelected,
    required this.onTap,
  });

  IconData get _icon => switch (status) {
    FeedStatusFilter.all => Icons.list_alt_rounded,
    FeedStatusFilter.pending => Icons.hourglass_empty_rounded,
    FeedStatusFilter.resolved => Icons.check_circle_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Filtrar status ${status.label}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryYellow
                : AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryYellow
                  : AppColors.borderLight,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _icon,
                  size: 14,
                  color: isSelected ? Colors.white : AppColors.textMuted,
                ),
                const SizedBox(width: 5),
                Text(
                  status.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textDark,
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

class _StyledDropdown<T> extends StatelessWidget {
  final T value;
  final String semanticLabel;
  final IconData prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _StyledDropdown({
    super.key,
    required this.value,
    required this.semanticLabel,
    required this.prefixIcon,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(prefixIcon, size: 18, color: AppColors.primaryYellowDark),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  dropdownColor: AppColors.cardBackground,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textMuted,
                  ),
                  style: const TextStyle(
                    fontSize: 13.5,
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
    );
  }
}
