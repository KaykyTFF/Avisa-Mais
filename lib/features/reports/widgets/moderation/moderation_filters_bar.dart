import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Filtros horizontais de status e tipo de alvo da fila de moderação.
class ModerationFiltersBar extends StatelessWidget {
  final String? selectedStatus;
  final String? selectedTargetType;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onTargetTypeChanged;

  const ModerationFiltersBar({
    super.key,
    required this.selectedStatus,
    required this.selectedTargetType,
    required this.onStatusChanged,
    required this.onTargetTypeChanged,
  });

  static const List<(String?, String)> _statusOptions = [
    (null, 'Todas'),
    ('OPEN', 'Abertas'),
    ('IN_REVIEW', 'Em análise'),
    ('RESOLVED', 'Resolvidas'),
    ('DISMISSED', 'Descartadas'),
  ];

  static const List<(String?, String)> _targetOptions = [
    (null, 'Todos os alvos'),
    ('ISSUE', 'Ocorrências'),
    ('COMMENT', 'Comentários'),
    ('USER', 'Usuários'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _statusOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _FilterPill(
                  label: _statusOptions[i].$2,
                  isSelected: selectedStatus == _statusOptions[i].$1,
                  onTap: () => onStatusChanged(_statusOptions[i].$1),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _targetOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _FilterPill(
                  label: _targetOptions[i].$2,
                  isSelected: selectedTargetType == _targetOptions[i].$1,
                  subtle: true,
                  onTap: () => onTargetTypeChanged(_targetOptions[i].$1),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool subtle;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    this.subtle = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = subtle ? AppColors.textWarmBrown : AppColors.primaryYellow;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? activeBg : AppColors.borderLight,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
