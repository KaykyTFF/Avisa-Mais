import 'package:flutter/material.dart';

import 'settings_components.dart';

class SettingsPreferencesSection extends StatelessWidget {
  final bool notifyNewIssues;
  final bool notifyStatusChange;
  final bool notifyComments;
  final bool dataSaver;
  final bool soundAndVibration;
  final ValueChanged<bool> onNotifyNewIssuesChanged;
  final ValueChanged<bool> onNotifyStatusChangeChanged;
  final ValueChanged<bool> onNotifyCommentsChanged;
  final ValueChanged<bool> onDataSaverChanged;
  final ValueChanged<bool> onSoundAndVibrationChanged;

  const SettingsPreferencesSection({
    super.key,
    required this.notifyNewIssues,
    required this.notifyStatusChange,
    required this.notifyComments,
    required this.dataSaver,
    required this.soundAndVibration,
    required this.onNotifyNewIssuesChanged,
    required this.onNotifyStatusChangeChanged,
    required this.onNotifyCommentsChanged,
    required this.onDataSaverChanged,
    required this.onSoundAndVibrationChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsSectionHeader(title: 'NOTIFICAÇÕES & ALERTAS'),
        const SizedBox(height: 10),
        SettingsGroupCard(
          children: [
            SettingsSwitchItem(
              icon: Icons.notifications_active_outlined,
              title: 'Novas ocorrências no campus',
              subtitle: 'Avisar quando houver novos relatos no seu campus',
              value: notifyNewIssues,
              onChanged: onNotifyNewIssuesChanged,
            ),
            const Divider(height: 1, indent: 60),
            SettingsSwitchItem(
              icon: Icons.check_circle_outline_rounded,
              title: 'Atualizações de status',
              subtitle:
                  'Notificar quando uma demanda for resolvida ou atualizada',
              value: notifyStatusChange,
              onChanged: onNotifyStatusChangeChanged,
            ),
            const Divider(height: 1, indent: 60),
            SettingsSwitchItem(
              icon: Icons.comment_outlined,
              title: 'Comentários e respostas',
              subtitle: 'Alertas de novas mensagens em suas ocorrências',
              value: notifyComments,
              onChanged: onNotifyCommentsChanged,
            ),
          ],
        ),
        const SizedBox(height: 22),
        const SettingsSectionHeader(title: 'PREFERÊNCIAS & SISTEMA'),
        const SizedBox(height: 10),
        SettingsGroupCard(
          children: [
            SettingsSwitchItem(
              icon: Icons.data_saver_on_rounded,
              title: 'Economia de dados móveis',
              subtitle: 'Carregar imagens em resolução reduzida',
              value: dataSaver,
              onChanged: onDataSaverChanged,
            ),
            const Divider(height: 1, indent: 60),
            SettingsSwitchItem(
              icon: Icons.volume_up_outlined,
              title: 'Sons e vibrações',
              subtitle: 'Feedback háptico ao votar ou relatar',
              value: soundAndVibration,
              onChanged: onSoundAndVibrationChanged,
            ),
          ],
        ),
      ],
    );
  }
}
