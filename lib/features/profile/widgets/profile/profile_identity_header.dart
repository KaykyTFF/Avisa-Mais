import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ProfileIdentityHeader extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String campus;
  final String matricula;
  final String sectorBadge;
  final bool isVerifiedSector;
  final bool canEdit;
  final VoidCallback onEditName;

  const ProfileIdentityHeader({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.campus,
    required this.matricula,
    this.sectorBadge = '',
    this.isVerifiedSector = false,
    required this.canEdit,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                userName,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (isVerifiedSector) ...[
              const SizedBox(width: 6),
              const Tooltip(
                message: 'Setor verificado',
                child: Icon(
                  Icons.verified_rounded,
                  key: Key('sector_verified_badge'),
                  size: 22,
                  color: AppColors.primaryYellow,
                ),
              ),
            ],
            if (canEdit) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: 'Editar nome',
                child: Material(
                  color: AppColors.primaryYellowSoft,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('edit_profile_name_button'),
                    onTap: onEditName,
                    customBorder: const CircleBorder(),
                    child: const Padding(
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.edit_rounded,
                        size: 16,
                        color: AppColors.primaryYellow,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          userEmail,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        if (campus.isNotEmpty ||
            matricula.isNotEmpty ||
            sectorBadge.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (sectorBadge.isNotEmpty)
                _ProfileInfoBadge(
                  icon: Icons.apartment_rounded,
                  label: sectorBadge,
                ),
              if (campus.isNotEmpty)
                _ProfileInfoBadge(icon: Icons.school_outlined, label: campus),
              if (matricula.isNotEmpty)
                _ProfileInfoBadge(
                  icon: Icons.badge_outlined,
                  label: 'Matrícula: $matricula',
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ProfileInfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ProfileInfoBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryYellow),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
