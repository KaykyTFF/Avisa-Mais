import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ProfileIdentityHeader extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String campus;
  final String matricula;
  final bool canEdit;
  final VoidCallback onEditName;

  const ProfileIdentityHeader({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.campus,
    required this.matricula,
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
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (canEdit) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: onEditName,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 18,
                    color: AppColors.primaryYellowDark,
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
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textLight,
          ),
        ),
        if (campus.isNotEmpty || matricula.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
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

  const _ProfileInfoBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryYellowSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryYellowDark),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryYellowDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
