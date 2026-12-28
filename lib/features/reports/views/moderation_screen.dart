import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/report_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/moderation/moderate_report_dialog.dart';
import '../widgets/moderation/moderation_filters_bar.dart';
import '../widgets/moderation/moderation_summary_row.dart';
import '../widgets/moderation/report_moderation_card.dart';

/// Painel visual de moderação restrito a moderadores (`STAFF` e `ADMIN`).
class ModerationScreen extends StatefulWidget {
  const ModerationScreen({super.key});

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen> {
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
      if (!mounted) return;
      final canMod = _authViewModel.isLoggedIn &&
          (_authViewModel.currentUser?.canModerate ?? false);
      if (canMod) unawaited(_reportsViewModel.loadModerationQueue());
    });
  }

  Future<void> _openModerateDialog(ReportModel report) async {
    final applied = await showModerateReportDialog(
      context,
      report: report,
      onSubmit: _reportsViewModel.moderateReport,
      getLastError: () => _reportsViewModel.error,
    );
    if (!mounted || !applied) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Decisão de moderação aplicada com sucesso.'),
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _openIssue(String issueId) {
    Navigator.of(context).pushNamed(AppRoutes.issueDetail, arguments: issueId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: ListenableBuilder(
        listenable: _stateListenable,
        builder: (context, _) {
          final user = _authViewModel.currentUser;
          final isAuthorized = _authViewModel.isLoggedIn && (user?.canModerate ?? false);

          return Column(
            children: [
              AppHeroHeader(
                key: const Key('moderation_hero_header'),
                trailing: AppHeroNotificationButton(
                  unreadCount: _notificationsViewModel.unreadCount,
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.notifications),
                ),
              ),
              Expanded(
                child: isAuthorized
                    ? _buildAuthorizedBody()
                    : _ModerationRestrictedView(
                        onBackHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.home,
                          (_) => false,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAuthorizedBody() {
    final reports = _reportsViewModel.queueReports;
    final hasFilters = _reportsViewModel.statusFilter != null ||
        _reportsViewModel.targetTypeFilter != null;

    return RefreshIndicator(
      color: AppColors.primaryYellow,
      onRefresh: () => _reportsViewModel.loadModerationQueue(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageTitleRow(
                    title: 'Painel de Moderação',
                    onBack: () => Navigator.of(context).pop(),
                    trailing: TextButton(
                      onPressed: _reportsViewModel.isLoadingQueue
                          ? null
                          : () => _reportsViewModel.loadModerationQueue(),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.cardBackground,
                        foregroundColor: AppColors.textDark,
                        side: const BorderSide(color: AppColors.borderLight),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Atualizar',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ModerationSummaryRow(
                    summary: _reportsViewModel.summary,
                    activeStatus: _reportsViewModel.statusFilter,
                    onSelectStatus: (status) =>
                        unawaited(_reportsViewModel.setStatusFilter(status)),
                  ),
                  const SizedBox(height: 14),
                  ModerationFiltersBar(
                    selectedStatus: _reportsViewModel.statusFilter,
                    selectedTargetType: _reportsViewModel.targetTypeFilter,
                    onStatusChanged: (status) =>
                        unawaited(_reportsViewModel.setStatusFilter(status)),
                    onTargetTypeChanged: (target) =>
                        unawaited(_reportsViewModel.setTargetTypeFilter(target)),
                  ),
                  const SizedBox(height: 16),
                  if (_reportsViewModel.isLoadingQueue && reports.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 56),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.primaryYellow),
                      ),
                    )
                  else if (reports.isEmpty)
                    _ModerationEmptyState(
                      hasError: _reportsViewModel.queueState.hasError,
                      errorMessage: _reportsViewModel.errorMessage,
                      hasFilters: hasFilters,
                      onRetry: () => _reportsViewModel.loadModerationQueue(),
                      onClearFilters: () => _reportsViewModel.clearFilters(),
                    )
                  else
                    for (final report in reports)
                      ReportModerationCard(
                        report: report,
                        isBusy: _reportsViewModel.moderatingReportId == report.id,
                        onOpenIssue: report.targetType == 'ISSUE'
                            ? () => _openIssue(report.targetId)
                            : null,
                        onModerate: () => _openModerateDialog(report),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModerationRestrictedView extends StatelessWidget {
  final VoidCallback onBackHome;

  const _ModerationRestrictedView({required this.onBackHome});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Acesso restrito a moderadores',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Apenas administradores do projeto e responsáveis de setor podem acessar o painel de moderação.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onBackHome,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryYellow,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModerationEmptyState extends StatelessWidget {
  final bool hasError;
  final String? errorMessage;
  final bool hasFilters;
  final VoidCallback onRetry;
  final VoidCallback onClearFilters;

  const _ModerationEmptyState({
    required this.hasError,
    required this.errorMessage,
    required this.hasFilters,
    required this.onRetry,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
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
            hasError
                ? (errorMessage ?? 'Não foi possível carregar as denúncias.')
                : (hasFilters
                    ? 'Nenhuma denúncia encontrada com os filtros atuais.'
                    : 'Nenhuma denúncia registrada no momento.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: hasError ? onRetry : (hasFilters ? onClearFilters : onRetry),
            child: Text(hasError ? 'Tentar novamente' : (hasFilters ? 'Limpar filtros' : 'Atualizar')),
          ),
        ],
      ),
    );
  }
}
