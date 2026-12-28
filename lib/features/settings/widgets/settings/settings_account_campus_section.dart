import 'package:flutter/material.dart';

import 'settings_components.dart';

/// Seção "CONTA & CAMPUS" da tela de configurações, incluindo atalhos de gestão e denúncias.
class SettingsAccountCampusSection extends StatelessWidget {
  final String campus;
  final bool isLoggedIn;
  final bool isSectorManager;
  final bool canModerate;
  final int pendingReportsCount;
  final VoidCallback onSelectCampus;
  final VoidCallback onChangePassword;
  final VoidCallback onManageSectors;
  final VoidCallback onOpenModeration;
  final VoidCallback onOpenMyReports;

  const SettingsAccountCampusSection({
    super.key,
    required this.campus,
    required this.isLoggedIn,
    required this.isSectorManager,
    required this.canModerate,
    required this.pendingReportsCount,
    required this.onSelectCampus,
    required this.onChangePassword,
    required this.onManageSectors,
    required this.onOpenModeration,
    required this.onOpenMyReports,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsSectionHeader(title: 'CONTA & CAMPUS'),
        const SizedBox(height: 10),
        SettingsGroupCard(
          children: [
            SettingsTileItem(
              icon: Icons.school_outlined,
              title: 'Campus Atual',
              subtitle: campus,
              onTap: onSelectCampus,
            ),
            const Divider(height: 1, indent: 60),
            SettingsTileItem(
              icon: Icons.lock_reset_rounded,
              title: 'Alterar Senha de Acesso',
              subtitle: 'Atualizar suas credenciais acadêmicas',
              onTap: onChangePassword,
            ),
            if (isSectorManager) ...[
              const Divider(height: 1, indent: 60),
              SettingsTileItem(
                icon: Icons.meeting_room_outlined,
                title: 'Salas e Setores do Campus',
                subtitle: 'Cadastrar novas salas ou setores ainda não listados',
                onTap: onManageSectors,
              ),
            ],
            if (canModerate) ...[
              const Divider(height: 1, indent: 60),
              SettingsTileItem(
                key: const Key('settings_moderation_tile'),
                icon: Icons.shield_outlined,
                title: 'Painel de Moderação',
                subtitle: pendingReportsCount > 0
                    ? '$pendingReportsCount denúncia(s) aguardando análise'
                    : 'Analisar denúncias de conteúdo e usuários',
                onTap: onOpenModeration,
              ),
            ],
            if (isLoggedIn) ...[
              const Divider(height: 1, indent: 60),
              SettingsTileItem(
                key: const Key('settings_my_reports_tile'),
                icon: Icons.flag_outlined,
                title: 'Minhas Denúncias',
                subtitle: 'Acompanhar o status das denúncias enviadas',
                onTap: onOpenMyReports,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
