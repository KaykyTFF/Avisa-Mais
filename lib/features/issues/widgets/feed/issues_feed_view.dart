import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';
import '../issue_card.dart';
import 'feed_active_filters_bar.dart';
import 'feed_filter_dropdown.dart';

class IssuesFeedView extends StatefulWidget {
  final String userName;
  final IssueViewModel viewModel;
  final TextEditingController searchController;
  final ValueChanged<String> onOpenIssue;

  const IssuesFeedView({
    super.key,
    required this.userName,
    required this.viewModel,
    required this.searchController,
    required this.onOpenIssue,
  });

  @override
  State<IssuesFeedView> createState() => _IssuesFeedViewState();
}

class _IssuesFeedViewState extends State<IssuesFeedView> {
  bool _isFilterOpen = false;

  void _toggleFilters() {
    setState(() => _isFilterOpen = !_isFilterOpen);
  }

  void _resetAll() {
    widget.searchController.clear();
    widget.viewModel.search('');
    widget.viewModel.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final issues = viewModel.issues;
        final hasAnyFilterOrSearch =
            viewModel.hasActiveFilters || viewModel.searchQuery.trim().isNotEmpty;

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Olá, ${widget.userName}!',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Bem-vindo de volta ao Avisa + IFPI.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _FeedSearchBar(
                      controller: widget.searchController,
                      isFilterOpen: _isFilterOpen,
                      activeFilterCount: viewModel.activeFilterCount,
                      onToggleFilters: _toggleFilters,
                      onSearch: () =>
                          viewModel.search(widget.searchController.text),
                    ),
                    FeedFilterDropdown(
                      isExpanded: _isFilterOpen,
                      selectedStatus: viewModel.statusFilter,
                      selectedSector: viewModel.sectorFilter,
                      selectedSort: viewModel.sortOrder,
                      availableSectors: viewModel.availableSectors,
                      hasActiveFilters: viewModel.hasActiveFilters,
                      onStatusChanged: viewModel.setStatusFilter,
                      onSectorChanged: viewModel.setSectorFilter,
                      onSortChanged: viewModel.setSortOrder,
                      onClearFilters: viewModel.clearFilters,
                    ),
                    if (!_isFilterOpen && viewModel.hasActiveFilters)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: FeedActiveFiltersBar(
                          selectedStatus: viewModel.statusFilter,
                          selectedSector: viewModel.sectorFilter,
                          selectedSort: viewModel.sortOrder,
                          onClearStatus: () =>
                              viewModel.setStatusFilter(FeedStatusFilter.all),
                          onClearSector: () => viewModel.setSectorFilter(null),
                          onClearSort: () =>
                              viewModel.setSortOrder(FeedSortOrder.recent),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            if (issues.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 60,
                    horizontal: 20,
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 56,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Nenhuma ocorrência encontrada',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (hasAnyFilterOrSearch) ...[
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _resetAll,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryYellowDark,
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text(
                              'Limpar filtros',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final issue = issues[index];
                      return IssueCard(
                        issue: issue,
                        onTap: () => widget.onOpenIssue(issue.id),
                        onUpvote: () => viewModel.toggleUpvote(issue.id),
                        onDownvote: () => viewModel.toggleDownvote(issue.id),
                      );
                    },
                    childCount: issues.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FeedSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isFilterOpen;
  final int activeFilterCount;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;

  const _FeedSearchBar({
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isFilterOpen ? AppColors.primaryYellow : Colors.grey.shade200,
          width: isFilterOpen ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(fontSize: 14, color: AppColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Buscar por setor ou problema...',
                hintStyle: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 13,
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
                      : AppColors.primaryYellow,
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
          Container(height: 22, width: 1, color: Colors.grey.shade300),
          IconButton(
            tooltip: 'Pesquisar',
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.primaryYellow,
              size: 26,
            ),
            splashRadius: 20,
            onPressed: onSearch,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
