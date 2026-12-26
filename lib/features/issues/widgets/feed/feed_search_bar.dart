import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Barra de busca flutuante da tela inicial com botão de filtros e contador de ativos.
class FeedSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isFilterOpen;
  final int activeFilterCount;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;

  const FeedSearchBar({
    super.key,
    required this.controller,
    required this.isFilterOpen,
    required this.activeFilterCount,
    required this.onToggleFilters,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final highlightFilter = isFilterOpen || activeFilterCount > 0;

    return Container(
      key: const Key('feed_search_bar'),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: isFilterOpen ? AppColors.primaryYellow : AppColors.borderLight,
          width: isFilterOpen ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Pesquisar',
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
              size: 22,
            ),
            splashRadius: 20,
            onPressed: onSearch,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              style: const TextStyle(fontSize: 14, color: AppColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Buscar por setor ou problema...',
                hintStyle: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 13.5,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                key: const Key('feed_filter_button'),
                tooltip: isFilterOpen ? 'Fechar filtros' : 'Abrir filtros',
                icon: Icon(
                  Icons.tune_rounded,
                  color: highlightFilter
                      ? AppColors.primaryYellowDark
                      : AppColors.textMuted,
                  size: 22,
                ),
                splashRadius: 20,
                onPressed: onToggleFilters,
              ),
              if (activeFilterCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryYellow,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$activeFilterCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
