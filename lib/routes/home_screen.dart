import 'dart:async';

import 'package:flutter/material.dart';

import '../core/di/app_dependencies.dart';
import '../core/theme/app_colors.dart';
import '../features/issues/views/create_issue_screen.dart';
import '../features/issues/views/history_screen.dart';
import '../features/issues/views/issue_detail_screen.dart';
import '../features/issues/widgets/feed/issues_feed_view.dart';
import '../features/notifications/views/notifications_screen.dart';
import '../features/profile/views/profile_screen.dart';
import '../features/settings/views/settings_screen.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/app_hero_header.dart';
import '../widgets/manage_sectors_dialog.dart';
import 'app_routes.dart';

/// Shell principal de navegação por abas do aplicativo (compositor de features).
class HomeScreen extends StatefulWidget {
  final String userName;
  final AppNavTab initialTab;

  const HomeScreen({
    super.key,
    this.userName = 'Usuário',
    this.initialTab = AppNavTab.home,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AppNavTab _currentTab;
  String? _selectedIssueId;
  final TextEditingController _searchController = TextEditingController();
  final _viewModel = AppDependencies.instance.issueViewModel;
  final _historyViewModel = AppDependencies.instance.historyViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;
  final _notificationsViewModel =
      AppDependencies.instance.notificationsViewModel;
  final _reportsViewModel = AppDependencies.instance.reportsViewModel;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
    _searchController.addListener(() {
      _viewModel.search(_searchController.text);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel.refresh();
    });
    if (_authViewModel.isLoggedIn) {
      unawaited(_authViewModel.refreshProfile());
      unawaited(_authViewModel.loadCampuses());
      unawaited(_notificationsViewModel.loadNotifications(silent: true));
      if (_authViewModel.currentUser?.canModerate ?? false) {
        unawaited(_reportsViewModel.loadModerationQueue(silent: true));
      }
    }
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _currentTab = widget.initialTab;
      _selectedIssueId = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(AppNavTab tab) {
    if (_selectedIssueId == null && _currentTab == tab) return;
    setState(() {
      _selectedIssueId = null;
      _currentTab = tab;
    });
  }

  void _openManageSectors() {
    showManageSectorsDialog(
      context,
      listenable: _viewModel,
      getCampuses: () => _viewModel.campuses,
      getSectors: () => _viewModel.sectors,
      getSelectedCampusId: () => _viewModel.selectedCampusId,
      isLoading: () => _viewModel.isLoadingCatalog,
      onLoadAll: (id) => _viewModel.loadCampusesAndSectors(preferredCampusId: id),
      onSelectCampus: _viewModel.loadSectorsForCampus,
      onCreateSector: (campusId, name) =>
          _viewModel.createSector(campusId: campusId, name: name),
      getLastError: () => _viewModel.error,
      preferredCampusId: _authViewModel.currentUser?.campusId,
    );
  }

  Widget _buildActiveOverlay({
    required String resolvedUserName,
    required int unreadCount,
  }) {
    if (_selectedIssueId != null) {
      return IssueDetailScreen(
        key: ValueKey('issue_detail_${_selectedIssueId!}'),
        issueId: _selectedIssueId!,
        isEmbedded: true,
        showHeroHeader: false,
        onBack: () => setState(() => _selectedIssueId = null),
        onNotificationsTap: () => _selectTab(AppNavTab.notifications),
        unreadNotificationsCount: unreadCount,
      );
    }

    return switch (_currentTab) {
      AppNavTab.history => HistoryScreen(
          isEmbedded: true,
          showHeroHeader: false,
          onBackToHome: () => _selectTab(AppNavTab.home),
          onOpenIssue: (id) => setState(() => _selectedIssueId = id),
          onOpenCreateIssue: (_authViewModel.currentUser?.isSectorManager ?? false)
              ? _openManageSectors
              : () => _selectTab(AppNavTab.create),
          onNotificationsTap: () => _selectTab(AppNavTab.notifications),
          unreadNotificationsCount: unreadCount,
        ),
      AppNavTab.create => CreateIssueScreen(
          isEmbedded: true,
          showHeroHeader: false,
          onBackToHome: () => _selectTab(AppNavTab.home),
          onIssueCreated: (_) {
            unawaited(_historyViewModel.loadHistory());
            _selectTab(AppNavTab.home);
          },
          onOpenIssue: (id) => setState(() => _selectedIssueId = id),
          onNotificationsTap: () => _selectTab(AppNavTab.notifications),
          unreadNotificationsCount: unreadCount,
        ),
      AppNavTab.profile => ProfileScreen(
          initialName: resolvedUserName,
          isEmbedded: true,
          showHeroHeader: false,
          onBackToHome: () => _selectTab(AppNavTab.home),
          onNotificationsTap: () => _selectTab(AppNavTab.notifications),
          unreadNotificationsCount: unreadCount,
        ),
      AppNavTab.settings => SettingsScreen(
          isEmbedded: true,
          showHeroHeader: false,
          onBackToHome: () => _selectTab(AppNavTab.home),
          onNotificationsTap: () => _selectTab(AppNavTab.notifications),
          unreadNotificationsCount: unreadCount,
        ),
      AppNavTab.notifications => NotificationsScreen(
          isEmbedded: true,
          showHeroHeader: false,
          onBackToHome: () => _selectTab(AppNavTab.home),
          onOpenIssue: (id) => setState(() => _selectedIssueId = id),
        ),
      AppNavTab.home || AppNavTab.none => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final canPop = _selectedIssueId == null && _currentTab == AppNavTab.home;
    final showHomeFeed =
        _selectedIssueId == null && _currentTab == AppNavTab.home;
    final isOnNotifications =
        _selectedIssueId == null && _currentTab == AppNavTab.notifications;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selectedIssueId != null) {
          setState(() => _selectedIssueId = null);
        } else if (_currentTab != AppNavTab.home) {
          setState(() => _currentTab = AppNavTab.home);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            _authViewModel,
            _notificationsViewModel,
            _reportsViewModel,
          ]),
          builder: (context, _) {
            final currentUser = _authViewModel.currentUser;
            final activeName = currentUser?.name.trim() ?? '';
            final resolvedUserName = activeName.isNotEmpty
                ? activeName
                : widget.userName;
            final isSectorManager = currentUser?.isSectorManager ?? false;
            final canModerate =
                _authViewModel.isLoggedIn && (currentUser?.canModerate ?? false);
            final unreadCount = _notificationsViewModel.unreadCount;

            return Stack(
              fit: StackFit.expand,
              children: [
                Offstage(
                  offstage: !showHomeFeed,
                  child: TickerMode(
                    enabled: showHomeFeed,
                    child: IssuesFeedView(
                      userName: resolvedUserName,
                      isSectorManager: isSectorManager,
                      sectorDisplayName: currentUser?.sectorDisplayName,
                      viewModel: _viewModel,
                      searchController: _searchController,
                      unreadNotificationsCount: unreadCount,
                      pendingModerationCount: _reportsViewModel.pendingCount,
                      onOpenIssue: (id) =>
                          setState(() => _selectedIssueId = id),
                      onViewAll: () => _selectTab(AppNavTab.history),
                      onNotificationsTap: () =>
                          _selectTab(AppNavTab.notifications),
                      onModerationTap: canModerate
                          ? () => Navigator.of(context)
                              .pushNamed(AppRoutes.moderation)
                          : null,
                      onManageSectors:
                          isSectorManager ? _openManageSectors : null,
                    ),
                  ),
                ),
                if (!showHomeFeed)
                  Positioned.fill(
                    child: Column(
                      children: [
                        AppHeroHeader(
                          key: const Key('shared_hero_header'),
                          trailing: AppHeroNotificationButton(
                            unreadCount: unreadCount,
                            onTap: isOnNotifications
                                ? null
                                : () => _selectTab(AppNavTab.notifications),
                          ),
                        ),
                        Expanded(
                          child: _buildActiveOverlay(
                            resolvedUserName: resolvedUserName,
                            unreadCount: unreadCount,
                          ),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppBottomNavBar(
                    currentTab: _selectedIssueId != null
                        ? AppNavTab.none
                        : _currentTab,
                    isSectorMode: isSectorManager,
                    onHomeTap: () => _selectTab(AppNavTab.home),
                    onHistoryTap: () => _selectTab(AppNavTab.history),
                    onPlusTap: isSectorManager
                        ? _openManageSectors
                        : () => _selectTab(AppNavTab.create),
                    onProfileTap: () => _selectTab(AppNavTab.profile),
                    onSettingsTap: () => _selectTab(AppNavTab.settings),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
