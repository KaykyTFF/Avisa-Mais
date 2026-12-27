import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/history/history_empty_state.dart';
import '../widgets/history/history_filters.dart';
import '../widgets/history/history_issue_card.dart';
import '../widgets/history/history_metrics_row.dart';

class HistoryScreen extends StatefulWidget {
  final bool isEmbedded;
  final bool showHeroHeader;
  final VoidCallback? onBackToHome;
  final ValueChanged<String>? onOpenIssue;
  final VoidCallback? onOpenCreateIssue;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const HistoryScreen({
    super.key,
    this.isEmbedded = false,
    this.showHeroHeader = true,
    this.onBackToHome,
    this.onOpenIssue,
    this.onOpenCreateIssue,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _historyViewModel = AppDependencies.instance.historyViewModel;
  final _issueViewModel = AppDependencies.instance.issueViewModel;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _issueViewModel.addListener(_onIssuesMutated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _historyViewModel.loadHistory();
    });
  }

  @override
  void dispose() {
    _issueViewModel.removeListener(_onIssuesMutated);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onIssuesMutated() {
    if (!mounted) return;
    unawaited(_historyViewModel.loadHistory());
  }

  void _onSearchChanged() {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _historyViewModel.setSearchQuery(_searchController.text);
    });
  }

  void _openIssueDetail(String issueId) {
    if (widget.isEmbedded && widget.onOpenIssue != null) {
      widget.onOpenIssue!(issueId);
    } else {
      Navigator.of(context)
          .pushNamed(AppRoutes.issueDetail, arguments: issueId);
    }
  }

  void _openCreateIssue() {
    if (widget.isEmbedded && widget.onOpenCreateIssue != null) {
      widget.onOpenCreateIssue!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.createIssue);
    }
  }

  void _openNotifications() {
    if (widget.onNotificationsTap != null) {
      widget.onNotificationsTap!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.notifications);
    }
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _historyViewModel.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.isEmbedded
          ? Colors.transparent
          : AppColors.backgroundLight,
      body: Stack(
        children: [
          ListenableBuilder(
            listenable: _historyViewModel,
            builder: (context, _) {
              final metrics = _historyViewModel.metrics;

              return Column(
                children: [
                  if (widget.showHeroHeader)
                    AppHeroHeader(
                      key: const Key('history_hero_header'),
                      trailing: AppHeroNotificationButton(
                        unreadCount: widget.unreadNotificationsCount,
                        onTap: _openNotifications,
                      ),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryYellow,
                      onRefresh: _historyViewModel.loadHistory,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildPageTitle(),
                                  const SizedBox(height: 14),
                                  HistorySearchSortBar(
                                    controller: _searchController,
                                    currentSort: _historyViewModel.sort,
                                    onSortChanged: _historyViewModel.setSort,
                                  ),
                                  const SizedBox(height: 16),
                                  HistoryMetricsRow(
                                    total: metrics.total,
                                    resolved: metrics.resolved,
                                    pending: metrics.pending + metrics.inProgress,
                                  ),
                                  const SizedBox(height: 16),
                                  HistoryFilterChips(
                                    currentFilter: _historyViewModel.filter,
                                    onFilterChanged: _historyViewModel.setFilter,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _buildContentSliver(),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (!widget.isEmbedded)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppBottomNavBar(
                currentTab: AppNavTab.history,
                onHomeTap: () => Navigator.of(context)
                    .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false),
                onHistoryTap: () {},
                onPlusTap: _openCreateIssue,
                onProfileTap: () =>
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.profile),
                onSettingsTap: () =>
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.settings),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPageTitle() {
    return AppPageTitleRow(
      title: 'Histórico de Demandas',
      onBack: () {
        if (widget.isEmbedded && widget.onBackToHome != null) {
          widget.onBackToHome!();
        } else {
          Navigator.of(context).pop();
        }
      },
    );
  }

  Widget _buildContentSliver() {
    final items = _historyViewModel.items;
    if (_historyViewModel.isLoading && items.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 64),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primaryYellow),
          ),
        ),
      );
    }

    if (_historyViewModel.requiresLoginForFilter) {
      return SliverToBoxAdapter(
        child: HistoryStatusBanner(
          icon: Icons.lock_outline_rounded,
          title: 'Faça login para ver suas atividades',
          subtitle: 'Entre na sua conta para acompanhar as ocorrências que você criou ou apoiou.',
          actionLabel: 'Ver todas',
          onAction: _resetFilters,
        ),
      );
    }

    if (_historyViewModel.state.hasError && items.isEmpty) {
      return SliverToBoxAdapter(
        child: HistoryStatusBanner(
          icon: Icons.cloud_off_rounded,
          title: 'Não foi possível carregar o histórico',
          subtitle:
              _historyViewModel.errorMessage ??
              'Verifique sua conexão e tente novamente.',
          actionLabel: 'Tentar novamente',
          onAction: _historyViewModel.loadHistory,
        ),
      );
    }

    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: HistoryEmptyState(onResetFilters: _resetFilters),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => HistoryIssueCard(
            item: items[index],
            onTap: () => _openIssueDetail(items[index].id),
          ),
          childCount: items.length,
        ),
      ),
    );
  }
}
