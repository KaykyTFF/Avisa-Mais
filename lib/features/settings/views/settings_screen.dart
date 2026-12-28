import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../../../widgets/manage_sectors_dialog.dart';
import '../widgets/settings/change_password_dialog.dart';
import '../widgets/settings/settings_account_actions.dart';
import '../widgets/settings/settings_components.dart';
import '../widgets/settings/settings_dialogs.dart';
import '../widgets/settings/settings_institutional_section.dart';
import '../widgets/settings/settings_preferences_section.dart';

class SettingsScreen extends StatefulWidget {
  final bool isEmbedded;
  final bool showHeroHeader;
  final VoidCallback? onBackToHome;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const SettingsScreen({
    super.key,
    this.isEmbedded = false,
    this.showHeroHeader = true,
    this.onBackToHome,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authViewModel = AppDependencies.instance.authViewModel;
  final _issueViewModel = AppDependencies.instance.issueViewModel;

  bool _notifyNewIssues = true;
  bool _notifyStatusChange = true;
  bool _notifyComments = true;
  bool _dataSaver = false;
  bool _soundAndVibration = true;

  @override
  void initState() {
    super.initState();
    unawaited(_authViewModel.loadCampuses());
  }

  void _handleSelectCampus(String currentCampus) {
    if (!_authViewModel.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Faça login na sua conta para definir seu campus.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showChangeCampusDialog(
      context: context,
      currentCampus: currentCampus,
      campuses: _authViewModel.campuses,
      currentCampusId: _authViewModel.currentUser?.campusId,
      onSelected: (selectedName, selectedId) async {
        final ok = await _authViewModel.updateProfile(
          campus: selectedName,
          campusId: selectedId,
        );
        if (!mounted) return;
        if (!ok) {
          final error = _authViewModel.error;
          if (error != null) {
            ErrorFeedback.showSnackBar(context, error);
          }
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Campus alterado para: $selectedName'),
            backgroundColor: AppColors.textDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }

  void _handleChangePassword() {
    if (!_authViewModel.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Faça login na sua conta para alterar sua senha.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showChangePasswordDialog(
      context,
      onSubmitPassword: (currentPassword, newPassword) =>
          _authViewModel.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
      getLastError: () => _authViewModel.error,
    );
  }

  Future<void> _runAccountTermination(Future<bool> Function() action) async {
    final ok = await action();
    if (!mounted) return;
    if (!ok) {
      if (_authViewModel.error != null) {
        ErrorFeedback.showSnackBar(context, _authViewModel.error!);
      }
      return;
    }
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  void _handleLogout() => showLogoutConfirmationDialog(
        context: context,
        onConfirm: () => _runAccountTermination(_authViewModel.logout),
      );

  void _handleSuspendAccount() => showSuspendAccountDialog(
        context: context,
        onConfirm: () => _runAccountTermination(_authViewModel.suspendAccount),
      );

  void _handleDeleteAccount() => showDeleteAccountDialog(
        context: context,
        onConfirm: () => _runAccountTermination(_authViewModel.deleteAccount),
      );

  void _handleBack() {
    if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _openManageSectors() {
    showManageSectorsDialog(
      context,
      listenable: _issueViewModel,
      getCampuses: () => _issueViewModel.campuses,
      getSectors: () => _issueViewModel.sectors,
      getSelectedCampusId: () => _issueViewModel.selectedCampusId,
      isLoading: () => _issueViewModel.isLoadingCatalog,
      onLoadAll: (id) =>
          _issueViewModel.loadCampusesAndSectors(preferredCampusId: id),
      onSelectCampus: _issueViewModel.loadSectorsForCampus,
      onCreateSector: (campusId, name) =>
          _issueViewModel.createSector(campusId: campusId, name: name),
      getLastError: () => _issueViewModel.error,
      preferredCampusId: _authViewModel.currentUser?.campusId,
    );
  }

  void _openNotifications() {
    if (widget.onNotificationsTap != null) {
      widget.onNotificationsTap!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.notifications);
    }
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
            listenable: _authViewModel,
            builder: (context, _) {
              final isSectorManager = _authViewModel.currentUser?.isSectorManager ?? false;
              final rawCampus = _authViewModel.currentUser?.campus.trim() ?? '';
              final campus = rawCampus.isNotEmpty ? rawCampus : 'Não selecionado';

              return Column(
                children: [
                  if (widget.showHeroHeader)
                    AppHeroHeader(
                      key: const Key('settings_hero_header'),
                      trailing: AppHeroNotificationButton(
                        unreadCount: widget.unreadNotificationsCount,
                        onTap: _openNotifications,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppPageTitleRow(
                                title: 'Configurações',
                                onBack: _handleBack,
                              ),
                              const SizedBox(height: 14),
                              const SettingsSectionHeader(
                                title: 'CONTA & CAMPUS',
                              ),
                              const SizedBox(height: 10),
                              SettingsGroupCard(
                                children: [
                                  SettingsTileItem(
                                    icon: Icons.school_outlined,
                                    title: 'Campus Atual',
                                    subtitle: campus,
                                    onTap: () => _handleSelectCampus(campus),
                                  ),
                                  const Divider(height: 1, indent: 60),
                                  SettingsTileItem(
                                    icon: Icons.lock_reset_rounded,
                                    title: 'Alterar Senha de Acesso',
                                    subtitle:
                                        'Atualizar suas credenciais acadêmicas',
                                    onTap: _handleChangePassword,
                                  ),
                                  if (isSectorManager) ...[
                                    const Divider(height: 1, indent: 60),
                                    SettingsTileItem(
                                      icon: Icons.meeting_room_outlined,
                                      title: 'Salas e Setores do Campus',
                                      subtitle:
                                          'Cadastrar novas salas ou setores ainda não listados',
                                      onTap: _openManageSectors,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 22),
                              SettingsPreferencesSection(
                                notifyNewIssues: _notifyNewIssues,
                                notifyStatusChange: _notifyStatusChange,
                                notifyComments: _notifyComments,
                                dataSaver: _dataSaver,
                                soundAndVibration: _soundAndVibration,
                                onNotifyNewIssuesChanged: (val) =>
                                    setState(() => _notifyNewIssues = val),
                                onNotifyStatusChangeChanged: (val) =>
                                    setState(() => _notifyStatusChange = val),
                                onNotifyCommentsChanged: (val) =>
                                    setState(() => _notifyComments = val),
                                onDataSaverChanged: (val) =>
                                    setState(() => _dataSaver = val),
                                onSoundAndVibrationChanged: (val) =>
                                    setState(() => _soundAndVibration = val),
                              ),
                              const SizedBox(height: 22),
                              const SettingsInstitutionalSection(),
                              const SizedBox(height: 24),
                              SettingsAccountActions(
                                isLoggedIn: _authViewModel.isLoggedIn,
                                isBusy: _authViewModel.isLoading,
                                canManageAccountLifecycle: !isSectorManager,
                                onLogout: _handleLogout,
                                onSuspendAccount: _handleSuspendAccount,
                                onDeleteAccount: _handleDeleteAccount,
                              ),
                            ],
                          ),
                        ),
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
                currentTab: AppNavTab.settings,
                isSectorMode: _authViewModel.currentUser?.isSectorManager ?? false,
                onHomeTap: () => Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false),
                onHistoryTap: () => Navigator.of(context).pushReplacementNamed(AppRoutes.history),
                onPlusTap: () => (_authViewModel.currentUser?.isSectorManager ?? false)
                    ? _openManageSectors()
                    : Navigator.of(context).pushNamed(AppRoutes.createIssue),
                onProfileTap: () => Navigator.of(context).pushReplacementNamed(AppRoutes.profile),
                onSettingsTap: () {},
              ),
            ),
        ],
      ),
    );
  }
}
