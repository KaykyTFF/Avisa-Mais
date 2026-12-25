import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/notification_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/notification_state_views.dart';
import '../widgets/notification_tile_card.dart';

/// Tela de notificações exibindo avisos de status, comentários e apoios em ocorrências.
class NotificationsScreen extends StatefulWidget {
  final bool isEmbedded;
  final VoidCallback? onBackToHome;
  final ValueChanged<String>? onOpenIssue;

  const NotificationsScreen({
    super.key,
    this.isEmbedded = false,
    this.onBackToHome,
    this.onOpenIssue,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notificationsViewModel = AppDependencies.instance.notificationsViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_authViewModel.isLoggedIn) return;
      unawaited(_notificationsViewModel.loadNotifications());
    });
  }

  Future<void> _handleTapNotification(NotificationModel item) async {
    if (!item.isRead) {
      final ok = await _notificationsViewModel.markAsRead(item.id);
      if (!mounted) return;
      if (!ok && _notificationsViewModel.error != null) {
        ErrorFeedback.showSnackBar(context, _notificationsViewModel.error!);
      }
    }
    final issueId = item.issueId;
    if (issueId == null || issueId.trim().isEmpty) return;

    if (widget.onOpenIssue != null) {
      widget.onOpenIssue!(issueId);
    } else {
      await Navigator.of(context).pushNamed(
        AppRoutes.issueDetail,
        arguments: issueId,
      );
    }
  }

  Future<void> _handleMarkAllRead() async {
    final ok = await _notificationsViewModel.markAllAsRead();
    if (!mounted) return;
    if (!ok && _notificationsViewModel.error != null) {
      ErrorFeedback.showSnackBar(context, _notificationsViewModel.error!);
    }
  }

  void _handleBack() {
    if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge([_notificationsViewModel, _authViewModel]);

    return Scaffold(
      backgroundColor: widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      body: ListenableBuilder(
        listenable: listenable,
        builder: (context, _) {
          final isLoggedIn = _authViewModel.isLoggedIn;
          final items = _notificationsViewModel.notifications;
          final unreadCount = _notificationsViewModel.unreadCount;

          return Stack(
            fit: StackFit.expand,
            children: [
              RefreshIndicator(
                color: AppColors.primaryYellow,
                onRefresh: () async {
                  if (isLoggedIn) {
                    await _notificationsViewModel.loadNotifications();
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(bottom: 110),
                  children: [
                    AppHeroHeader(
                      key: const Key('notifications_hero_header'),
                      trailing: AppHeroNotificationButton(unreadCount: unreadCount),
                      body: _buildHeaderTitle(unreadCount, isLoggedIn),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isLoggedIn) ...[
                                _buildFilterRow(),
                                const SizedBox(height: 16),
                                _buildBodyContent(items),
                              ] else ...[
                                const SizedBox(height: 28),
                                NotificationGuestStateView(
                                  onLoginTap: () => Navigator.of(context)
                                      .pushNamedAndRemoveUntil(
                                        AppRoutes.login,
                                        (route) => false,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.isEmbedded)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppBottomNavBar(
                    currentTab: AppNavTab.notifications,
                    onHomeTap: () => Navigator.of(context)
                        .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false),
                    onHistoryTap: () =>
                        Navigator.of(context).pushReplacementNamed(AppRoutes.history),
                    onPlusTap: () => Navigator.of(context).pushNamed(AppRoutes.createIssue),
                    onProfileTap: () =>
                        Navigator.of(context).pushReplacementNamed(AppRoutes.profile),
                    onSettingsTap: () =>
                        Navigator.of(context).pushReplacementNamed(AppRoutes.settings),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderTitle(int unreadCount, bool isLoggedIn) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Voltar',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          splashRadius: 20,
          onPressed: _handleBack,
        ),
        const SizedBox(width: 4),
        const Expanded(
          child: Text(
            'Notificações',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (isLoggedIn && unreadCount > 0)
          TextButton(
            onPressed: _notificationsViewModel.isMarkingAll ? null : _handleMarkAllRead,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Marcar todas',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterRow() {
    final unreadOnly = _notificationsViewModel.unreadOnly;
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Todas'),
          selected: !unreadOnly,
          onSelected: (_) => unawaited(_notificationsViewModel.setUnreadOnly(false)),
        ),
        ChoiceChip(
          label: Text(
            _notificationsViewModel.unreadCount > 0
                ? 'Não lidas (${_notificationsViewModel.unreadCount})'
                : 'Não lidas',
          ),
          selected: unreadOnly,
          onSelected: (_) => unawaited(_notificationsViewModel.setUnreadOnly(true)),
        ),
      ],
    );
  }

  Widget _buildBodyContent(List<NotificationModel> items) {
    if (_notificationsViewModel.isLoading && items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryYellow),
        ),
      );
    }

    if (items.isEmpty) {
      return NotificationEmptyStateView(
        hasError: _notificationsViewModel.state.hasError,
        errorMessage: _notificationsViewModel.errorMessage,
        unreadOnly: _notificationsViewModel.unreadOnly,
        onRetry: _notificationsViewModel.loadNotifications,
      );
    }

    return Column(
      children: items
          .map(
            (item) => NotificationTileCard(
              notification: item,
              onTap: () => _handleTapNotification(item),
            ),
          )
          .toList(growable: false),
    );
  }
}
