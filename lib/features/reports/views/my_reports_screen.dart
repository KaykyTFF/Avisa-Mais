import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/moderation/report_moderation_card.dart';

/// Tela para qualquer usuário autenticado acompanhar o status das próprias denúncias.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  final _authViewModel = AppDependencies.instance.authViewModel;
  final _reportsViewModel = AppDependencies.instance.reportsViewModel;
  final _notificationsViewModel = AppDependencies.instance.notificationsViewModel;
  late final Listenable _stateListenable = Listenable.merge([
    _authViewModel,
    _reportsViewModel,
    _notificationsViewModel,
  ]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_authViewModel.isLoggedIn) return;
      unawaited(_reportsViewModel.loadMyReports());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: ListenableBuilder(
        listenable: _stateListenable,
        builder: (context, _) {
          final isLoggedIn = _authViewModel.isLoggedIn;
          final reports = _reportsViewModel.myReports;

          return Column(
            children: [
              AppHeroHeader(
                key: const Key('my_reports_hero_header'),
                trailing: AppHeroNotificationButton(
                  unreadCount: _notificationsViewModel.unreadCount,
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.notifications),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primaryYellow,
                  onRefresh: () async {
                    if (isLoggedIn) await _reportsViewModel.loadMyReports();
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppPageTitleRow(
                                title: 'Minhas Denúncias',
                                onBack: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(height: 14),
                              if (!isLoggedIn)
                                _buildStatusCard(
                                  message: 'Faça login para visualizar as denúncias enviadas por você.',
                                  actionLabel: 'Ir para login',
                                  onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(
                                    AppRoutes.login,
                                    (_) => false,
                                  ),
                                )
                              else if (_reportsViewModel.isLoadingMyReports && reports.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 56),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.primaryYellow,
                                    ),
                                  ),
                                )
                              else if (reports.isEmpty)
                                _buildStatusCard(
                                  message: _reportsViewModel.myReportsState.hasError
                                      ? (_reportsViewModel.errorMessage ??
                                          'Não foi possível carregar suas denúncias.')
                                      : 'Você ainda não enviou nenhuma denúncia.',
                                  actionLabel: 'Atualizar',
                                  onAction: _reportsViewModel.loadMyReports,
                                )
                              else
                                for (final report in reports)
                                  ReportModerationCard(
                                    report: report,
                                    showModeratorActions: false,
                                    onOpenIssue: report.targetType == 'ISSUE'
                                        ? () => Navigator.of(context).pushNamed(
                                              AppRoutes.issueDetail,
                                              arguments: report.targetId,
                                            )
                                        : null,
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusCard({
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
