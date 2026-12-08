import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';
import '../issue_card.dart';
import 'feed_active_filters_bar.dart';
import 'feed_filter_dropdown.dart';
import 'feed_hero_header.dart';
import 'feed_quick_filters.dart';

class IssuesFeedView extends StatefulWidget {
  final String userName;
  final IssueViewModel viewModel;
  final TextEditingController searchController;
  final ValueChanged<String> onOpenIssue;
  final VoidCallback? onViewAll;

  const IssuesFeedView({
    super.key,
    required this.userName,
    required this.viewModel,
    required this.searchController,
    required this.onOpenIssue,
    this.onViewAll,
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

  void _handleNotificationsTap() {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Você não possui novas notificações no momento.'),
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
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
        final hasExtraCollapsedFilters = !_isFilterOpen &&
            (viewModel.sectorFilter != null ||
                viewModel.sortOrder != FeedSortOrder.recent);

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: FeedHeroHeader(
                userName: widget.userName,
                searchController: widget.searchController,
                isFilterOpen: _isFilterOpen,
                activeFilterCount: viewModel.activeFilterCount,
                onToggleFilters: _toggleFilters,
                onSearch: () => viewModel.search(widget.searchController.text),
                onNotificationsTap: _handleNotificationsTap,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    if (hasExtraCollapsedFilters)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: FeedActiveFiltersBar(
                          selectedStatus: FeedStatusFilter.all,
                          selectedSector: viewModel.sectorFilter,
                          selectedSort: viewModel.sortOrder,
                          onClearStatus: () {},
                          onClearSector: () => viewModel.setSectorFilter(null),
                          onClearSort: () =>
                              viewModel.setSortOrder(FeedSortOrder.recent),
                        ),
                      ),
                    const SizedBox(height: 14),
                    FeedQuickFilters(
                      selectedStatus: viewModel.statusFilter,
                      totalCount: viewModel.totalCount,
                      pendingCount: viewModel.pendingCount,
                      resolvedCount: viewModel.resolvedCount,
                      onStatusChanged: viewModel.setStatusFilter,
                      onViewAll: widget.onViewAll,
                    ),
                  ],
                ),
              ),
            ),
            if (issues.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 48,
                    horizontal: 20,
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 54,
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
