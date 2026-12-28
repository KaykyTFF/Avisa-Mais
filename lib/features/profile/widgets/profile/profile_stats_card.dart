import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/user_model.dart';

class ProfileAvatar extends StatelessWidget {
  final VoidCallback? onTap;
  final String? avatarUrl;
  final bool canEdit;

  const ProfileAvatar({
    super.key,
    this.onTap,
    this.avatarUrl,
    this.canEdit = true,
  });

  Uint8List? _decodeDataUri(String raw) {
    if (!raw.startsWith('data:image/')) return null;
    final commaIndex = raw.indexOf(',');
    if (commaIndex <= 0 || commaIndex >= raw.length - 1) return null;
    try {
      return base64Decode(raw.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  Widget _buildDefaultIcon() => const Center(
        child: Icon(Icons.person_rounded, size: 68, color: AppColors.textMuted),
      );

  Widget _buildAvatarContent() {
    final raw = avatarUrl?.trim() ?? '';
    if (raw.isEmpty) return _buildDefaultIcon();
    final memoryBytes = _decodeDataUri(raw);
    if (memoryBytes != null) {
      return Image.memory(memoryBytes, width: 120, height: 120, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => _buildDefaultIcon());
    }
    return Image.network(raw, width: 120, height: 120, fit: BoxFit.cover, errorBuilder: (_, _, _) => _buildDefaultIcon());
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final avatar = Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.inputBackground,
            border: Border.all(color: Colors.white, width: 4.5),
          ),
          child: ClipOval(child: ColoredBox(color: AppColors.inputBackground, child: _buildAvatarContent())),
        ),
        if (canEdit)
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryYellow,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.2),
              ),
              child: Icon(hasPhoto ? Icons.edit_rounded : Icons.add_a_photo_rounded, color: Colors.white, size: 18),
            ),
          ),
      ],
    );
    if (!canEdit || onTap == null) return avatar;
    return Semantics(
      button: true,
      label: hasPhoto ? 'Alterar foto de perfil' : 'Adicionar foto de perfil',
      child: GestureDetector(key: const Key('profile_avatar_button'), onTap: onTap, child: avatar),
    );
  }
}

/// Métricas do perfil: para setores exibe Publicadas, Resolvidos, Pendentes e Excluídos;
/// para demais usuários exibe Publicadas, Avisos livres, Apoios e Críticas.
class ProfileStatsCard extends StatelessWidget {
  final UserIssueStatsModel stats;
  final bool isSectorManager;

  const ProfileStatsCard({
    super.key,
    required this.stats,
    this.isSectorManager = false,
  });

  @override
  Widget build(BuildContext context) {
    final limitReached = !isSectorManager && stats.hasReachedActiveLimit;
    final slotsColor = limitReached ? AppColors.error : AppColors.primaryYellow;
    final slotsBg = limitReached ? AppColors.errorBg : AppColors.primaryYellowSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ProfileMetricTile(
                key: const Key('profile_published_metric'),
                label: 'Publicadas',
                value: '${stats.publishedCount}',
                icon: Icons.assignment_rounded,
                color: AppColors.textDark,
                iconColor: AppColors.textDark,
                bgColor: AppColors.inputBackground,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: isSectorManager
                  ? _ProfileMetricTile(
                      key: const Key('profile_resolved_metric'),
                      label: 'Resolvidos',
                      value: '${stats.resolvedCount}',
                      icon: Icons.check_circle_outline_rounded,
                      color: AppColors.textDark,
                      iconColor: AppColors.primaryYellow,
                      bgColor: AppColors.primaryYellowSoft,
                    )
                  : _ProfileMetricTile(
                      key: const Key('profile_slots_metric'),
                      label: 'Avisos livres',
                      value: '${stats.availableSlots}/${stats.maxActive}',
                      icon: Icons.campaign_rounded,
                      color: limitReached ? AppColors.error : AppColors.textDark,
                      iconColor: slotsColor,
                      bgColor: slotsBg,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: isSectorManager
                  ? _ProfileMetricTile(
                      key: const Key('profile_pending_metric'),
                      label: 'Pendentes',
                      value: '${stats.activeCount}',
                      icon: Icons.schedule_rounded,
                      color: AppColors.textDark,
                      iconColor: AppColors.primaryYellow,
                      bgColor: AppColors.primaryYellowSoft,
                    )
                  : _ProfileMetricTile(
                      key: const Key('profile_upvotes_metric'),
                      label: 'Apoios (Up)',
                      value: '${stats.upvotesCount}',
                      icon: Icons.arrow_upward_rounded,
                      color: AppColors.textDark,
                      iconColor: AppColors.primaryYellow,
                      bgColor: AppColors.primaryYellowSoft,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: isSectorManager
                  ? _ProfileMetricTile(
                      key: const Key('profile_deleted_metric'),
                      label: 'Excluídos',
                      value: '${stats.deletedCount}',
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.textDark,
                      iconColor: AppColors.textDark,
                      bgColor: AppColors.inputBackground,
                    )
                  : _ProfileMetricTile(
                      key: const Key('profile_downvotes_metric'),
                      label: 'Críticas (Down)',
                      value: '${stats.downvotesCount}',
                      icon: Icons.arrow_downward_rounded,
                      color: AppColors.textDark,
                      iconColor: AppColors.textDark,
                      bgColor: AppColors.inputBackground,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: limitReached ? AppColors.errorBg : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: limitReached ? AppColors.error.withValues(alpha: 0.35) : AppColors.borderLight,
            ),
          ),
          child: Row(
            children: [
              Icon(
                limitReached ? Icons.info_outline_rounded : Icons.verified_outlined,
                size: 16,
                color: limitReached ? AppColors.error : AppColors.primaryYellow,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSectorManager
                      ? 'Acompanhe em tempo real o total de ocorrências publicadas, resolvidas, pendentes e excluídas.'
                      : (limitReached
                          ? 'Limite de ${stats.maxActive} ocorrências ativas atingido. Aguarde a resolução de uma para publicar outra.'
                          : 'Você pode manter até ${stats.maxActive} ocorrências ativas; ao resolver, a vaga volta.'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: limitReached ? AppColors.error : AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final Color bgColor;

  const _ProfileMetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
