import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

enum HistoryFilter { all, myIssues, inProgress, resolved, pending }

enum HistorySort { recent, oldest, mostVoted, mostDownvoted }

class HistorySearchSortBar extends StatelessWidget {
  final TextEditingController controller;
  final HistorySort currentSort;
  final ValueChanged<HistorySort> onSortChanged;

  const HistorySearchSortBar({
    super.key,
    required this.controller,
    required this.currentSort,
    required this.onSortChanged,
  });

  PopupMenuItem<HistorySort> _buildSortItem({
    required HistorySort value,
    required IconData icon,
    required String label,
  }) {
    final isSelected = currentSort == value;
    final fgColor = isSelected ? AppColors.textWarmBrown : AppColors.textDark;
    final iconColor =
        isSelected ? AppColors.textYellowLink : AppColors.textMuted;

    return PopupMenuItem<HistorySort>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: fgColor,
              ),
            ),
          ),
          if (isSelected)
            const Icon(
              Icons.check_rounded,
              size: 16,
              color: AppColors.textYellowLink,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Filtrar histórico...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textLight,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpar busca',
                        icon: const Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        onPressed: controller.clear,
                      )
                    : null,
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        PopupMenuButton<HistorySort>(
          key: const Key('history_sort_button'),
          tooltip: 'Ordenar histórico',
          initialValue: currentSort,
          onSelected: onSortChanged,
          color: AppColors.cardBackground,
          surfaceTintColor: Colors.transparent,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          itemBuilder: (_) => [
            _buildSortItem(
              value: HistorySort.recent,
              icon: Icons.schedule_rounded,
              label: 'Mais recentes',
            ),
            _buildSortItem(
              value: HistorySort.oldest,
              icon: Icons.history_rounded,
              label: 'Mais antigos',
            ),
            _buildSortItem(
              value: HistorySort.mostVoted,
              icon: Icons.arrow_upward_rounded,
              label: 'Mais votados bem',
            ),
            _buildSortItem(
              value: HistorySort.mostDownvoted,
              icon: Icons.arrow_downward_rounded,
              label: 'Mais votados mal',
            ),
          ],
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.swap_vert_rounded,
              color: AppColors.textYellowLink,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }
}

class HistoryFilterChips extends StatelessWidget {
  final HistoryFilter currentFilter;
  final ValueChanged<HistoryFilter> onFilterChanged;

  const HistoryFilterChips({
    super.key,
    required this.currentFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _FilterChipItem(
            label: 'Todas',
            icon: Icons.list_alt_rounded,
            isSelected: currentFilter == HistoryFilter.all,
            onTap: () => onFilterChanged(HistoryFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterChipItem(
            label: 'Minhas Atividades',
            icon: Icons.person_outline_rounded,
            isSelected: currentFilter == HistoryFilter.myIssues,
            onTap: () => onFilterChanged(HistoryFilter.myIssues),
          ),
          const SizedBox(width: 8),
          _FilterChipItem(
            label: 'Em andamento',
            icon: Icons.autorenew_rounded,
            isSelected: currentFilter == HistoryFilter.inProgress,
            onTap: () => onFilterChanged(HistoryFilter.inProgress),
          ),
          const SizedBox(width: 8),
          _FilterChipItem(
            label: 'Resolvidas',
            icon: Icons.check_circle_outline_rounded,
            isSelected: currentFilter == HistoryFilter.resolved,
            onTap: () => onFilterChanged(HistoryFilter.resolved),
          ),
          const SizedBox(width: 8),
          _FilterChipItem(
            label: 'Pendentes',
            icon: Icons.hourglass_empty_rounded,
            isSelected: currentFilter == HistoryFilter.pending,
            onTap: () => onFilterChanged(HistoryFilter.pending),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryYellow : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryYellow : AppColors.borderLight,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
