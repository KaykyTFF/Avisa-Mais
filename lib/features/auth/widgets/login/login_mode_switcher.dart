import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Alternador entre login de Usuário comum e Responsável de Setor.
class LoginModeSwitcher extends StatelessWidget {
  final bool isSectorMode;
  final ValueChanged<bool> onModeChanged;

  const LoginModeSwitcher({
    super.key,
    required this.isSectorMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          _buildSegment(
            key: const Key('login_mode_user'),
            label: 'Usuário',
            icon: Icons.person_outline_rounded,
            selected: !isSectorMode,
            onTap: () => onModeChanged(false),
          ),
          _buildSegment(
            key: const Key('login_mode_sector'),
            label: 'Setor',
            icon: Icons.apartment_rounded,
            selected: isSectorMode,
            onTap: () => onModeChanged(true),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryYellow : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textDark,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
