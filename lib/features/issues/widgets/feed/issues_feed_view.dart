import 'package:flutter/material.dart';

import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/issue_viewmodel.dart';
import '../issue_card.dart';
import 'feed_active_filters_bar.dart';
import 'feed_filter_dropdown.dart';
import 'feed_hero_header.dart';
import 'feed_section_widgets.dart';

class IssuesFeedView extends StatefulWidget {
  final String userName;
  final bool isSectorManager;
  final String? sectorDisplayName;
  final IssueViewModel viewModel;
  final TextEditingController searchController;
  final ValueChanged<String> onOpenIssue;
  final VoidCallback? onViewAll;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onModerationTap;
  final VoidCallback? onManageSectors;
  final int unreadNotificationsCount;
  final int pendingModerationCount;

  const IssuesFeedView({
    super.key,
    required this.userName,
    this.isSectorManager = false,
    this.sectorDisplayName,
    required this.viewModel,
    required this.searchController,
    required this.onOpenIssue,
    this.onViewAll,
    this.onNotificationsTap,
    this.onModerationTap,
    this.onManageSectors,
    this.unreadNotificationsCount = 0,
    this.pendingModerationCount = 0,
  });

  @override
  State<IssuesFeedView> createState() => _IssuesFeedViewState();
}

class _IssuesFeedViewState extends State<IssuesFeedView> {
  final ScrollController _scrollController = ScrollController();
  bool _isFilterOpen = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleFilters() {
    final nextOpen = !_isFilterOpen;
    setState(() => _isFilterOpen = nextOpen);
    if (nextOpen &&
        _scrollController.hasClients &&
        _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _resetAll() {
    widget.searchController.clear();
    widget.viewModel.search('');
    widget.viewModel.clearFilters();
  }

  Future<void> _handleVote(String issueId, {required bool isUpvote}) async {
    if (widget.isSectorManager) return;
    final ok = isUpvote
        ? await widget.viewModel.submitUpvote(issueId)
        : await widget.viewModel.submitDownvote(issueId);
    if (!mounted || ok) return;
    final error = widget.viewModel.error;
    if (error != null) ErrorFeedback.showSnackBar(context, error);
  }

  void _handleNotificationsTap() {
    if (widget.onNotificationsTap != null) {
      widget.onNotificationsTap!();
      return;
    }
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

        return RefreshIndicator(
          color: AppColors.primaryYellow,
          onRefresh: viewModel.refresh,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              FeedHeroHeader(
                userName: widget.userName,
                isSectorManager: widget.isSectorManager,
                sectorDisplayName: widget.sectorDisplayName,
                searchController: widget.searchController,
                isFilterOpen: _isFilterOpen,
                activeFilterCount: viewModel.activeFilterCount,
                unreadNotificationsCount: widget.unreadNotificationsCount,
                pendingModerationCount: widget.pendingModerationCount,
                onToggleFilters: _toggleFilters,
                onSearch: () => viewModel.search(widget.searchController.text),
                onNotificationsTap: _handleNotificationsTap,
                onModerationTap: widget.onModerationTap,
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
                        totalCount: viewModel.totalCount,
                        pendingCount: viewModel.pendingCount,
                        resolvedCount: viewModel.resolvedCount,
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
                      const SizedBox(height: 12),
                      FeedSectionHeader(
                        isSectorManager: widget.isSectorManager,
                        onManageSectors: widget.onManageSectors,
                        onViewAll: widget.onViewAll,
                      ),
                    ],
                  ),
                ),
              ),
              if (viewModel.isLoading && issues.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryYellow,
                      ),
                    ),
                  ),
                )
              else if (issues.isEmpty)
                SliverToBoxAdapter(
                  child: FeedEmptyState(
                    hasError: viewModel.state.hasError,
                    errorMessage: viewModel.errorMessage,
                    hasAnyFilterOrSearch: hasAnyFilterOrSearch,
                    onRetry: viewModel.refresh,
                    onResetAll: _resetAll,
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
                          isVoting: viewModel.isVoting(issue.id),
                          canVote: !widget.isSectorManager,
                          onTap: () => widget.onOpenIssue(issue.id),
                          onUpvote: () => _handleVote(issue.id, isUpvote: true),
                          onDownvote: () =>
                              _handleVote(issue.id, isUpvote: false),
                        );
                      },
                      childCount: issues.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
