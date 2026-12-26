import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/profile/profile_identity_header.dart';
import '../widgets/profile/profile_modals.dart';
import '../widgets/profile/profile_stats_card.dart';

class ProfileScreen extends StatefulWidget {
  final String initialName;
  final String initialEmail;
  final bool isEmbedded;
  final bool showHeroHeader;
  final VoidCallback? onBackToHome;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const ProfileScreen({
    super.key,
    this.initialName = 'Convidado',
    this.initialEmail = '',
    this.isEmbedded = false,
    this.showHeroHeader = true,
    this.onBackToHome,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _issueViewModel = AppDependencies.instance.issueViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;

  void _showStatusSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _editName(String currentName) {
    if (!_authViewModel.isLoggedIn) {
      _showStatusSnack('Faça login na sua conta para editar seu perfil.');
      return;
    }

    showEditProfileNameDialog(
      context: context,
      currentName: currentName,
      onSave: (updatedName) async {
        final ok = await _authViewModel.updateProfile(name: updatedName);
        if (!mounted) return;
        if (ok) {
          _showStatusSnack('Nome atualizado com sucesso!');
        } else if (_authViewModel.error != null) {
          ErrorFeedback.showSnackBar(context, _authViewModel.error!);
        }
      },
    );
  }

  Future<void> _pickPhoto({required bool fromCamera}) async {
    final result = await _authViewModel.pickProfilePhoto(
      fromCamera: fromCamera,
    );
    if (!mounted || result == null) return;
    if (result) {
      _showStatusSnack('Foto de perfil atualizada com sucesso!');
    } else if (_authViewModel.error != null) {
      ErrorFeedback.showSnackBar(context, _authViewModel.error!);
    }
  }

  void _openPhotoOptions(bool hasPhoto) {
    if (!_authViewModel.isLoggedIn) {
      _showStatusSnack(
        'Faça login na sua conta para alterar a foto de perfil.',
      );
      return;
    }

    showChangeProfilePhotoModal(
      context: context,
      hasPhoto: hasPhoto,
      onPickFromGallery: () => _pickPhoto(fromCamera: false),
      onPickFromCamera: () => _pickPhoto(fromCamera: true),
      onEnterImageUrl: () => showAvatarUrlDialog(
        context: context,
        onSaveUrl: (url) async {
          final ok = await _authViewModel.updateProfile(avatarUrl: url);
          if (!mounted) return;
          if (ok) {
            _showStatusSnack('Foto de perfil sincronizada com sucesso!');
          } else if (_authViewModel.error != null) {
            ErrorFeedback.showSnackBar(context, _authViewModel.error!);
          }
        },
      ),
      onRemovePhoto: () async {
        final ok = await _authViewModel.removeProfilePhoto();
        if (!mounted) return;
        if (ok) {
          _showStatusSnack('Foto de perfil removida.');
        } else if (_authViewModel.error != null) {
          ErrorFeedback.showSnackBar(context, _authViewModel.error!);
        }
      },
    );
  }

  void _handleBack() {
    if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop();
    }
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
      backgroundColor:
          widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      body: ListenableBuilder(
        listenable: _authViewModel,
        builder: (context, _) {
          final user = _authViewModel.currentUser;
          final userName = (user?.name.trim().isNotEmpty ?? false)
              ? user!.name.trim()
              : widget.initialName;
          final userEmail = (user?.email.trim().isNotEmpty ?? false)
              ? user!.email.trim()
              : (widget.initialEmail.isNotEmpty
                  ? widget.initialEmail
                  : 'Modo visitante — entre na sua conta para sincronizar');
          final hasPhoto =
              user?.avatarUrl != null && user!.avatarUrl!.trim().isNotEmpty;

          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: Container(color: AppColors.backgroundLight),
              ),
              Column(
                children: [
                  if (widget.showHeroHeader)
                    AppHeroHeader(
                      key: const Key('profile_hero_header'),
                      trailing: AppHeroNotificationButton(
                        unreadCount: widget.unreadNotificationsCount,
                        onTap: _openNotifications,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppPageTitleRow(
                                title: 'Meu Perfil',
                                onBack: _handleBack,
                              ),
                              const SizedBox(height: 10),
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.topCenter,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 60),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBackground,
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.10),
                                          blurRadius: 30,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(22, 68, 22, 28),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          ProfileIdentityHeader(
                                            userName: userName,
                                            userEmail: userEmail,
                                            campus: user?.campus.trim() ?? '',
                                            matricula: user?.matricula.trim() ?? '',
                                            canEdit: _authViewModel.isLoggedIn,
                                            onEditName: () => _editName(userName),
                                          ),
                                          const SizedBox(height: 22),
                                          ListenableBuilder(
                                            listenable: _issueViewModel,
                                            builder: (context, _) => ProfileStatsCard(
                                              registeredCount: _issueViewModel.totalCount,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          OutlinedButton.icon(
                                            onPressed: () => Navigator.of(context)
                                                .pushNamed(AppRoutes.settings),
                                            icon: const Icon(
                                              Icons.settings_outlined,
                                              color: AppColors.textDark,
                                              size: 20,
                                            ),
                                            label: const Text(
                                              'Configurações',
                                              style: TextStyle(
                                                color: AppColors.textDark,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              side: BorderSide(color: Colors.grey.shade300),
                                              backgroundColor: AppColors.inputBackground,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(18),
                                              ),
                                              padding: const EdgeInsets.symmetric(vertical: 14),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    child: ProfileAvatar(
                                      avatarUrl: user?.avatarUrl,
                                      onTap: () => _openPhotoOptions(hasPhoto),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!widget.isEmbedded)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppBottomNavBar(
                    currentTab: AppNavTab.profile,
                    onHomeTap: () =>
                        Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.home,
                      (route) => false,
                      arguments: userName,
                    ),
                    onHistoryTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.history),
                    onPlusTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.createIssue),
                    onProfileTap: () {},
                    onSettingsTap: () => Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.settings),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
