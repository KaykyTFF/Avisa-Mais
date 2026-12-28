import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Card informativo exibido caso um responsável de setor acesse a rota de
/// criação de ocorrências, oferecendo acesso direto ao cadastro de setores.
class SectorCreateBlockedCard extends StatelessWidget {
  final VoidCallback onOpenManageSectors;

  const SectorCreateBlockedCard({
    super.key,
    required this.onOpenManageSectors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('sector_create_issue_blocked'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.add_business_rounded,
            size: 42,
            color: AppColors.primaryYellow,
          ),
          const SizedBox(height: 12),
          const Text(
            'Modo do Setor',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Responsáveis de setor não criam ocorrências. Você pode cadastrar novas salas ou setores para o campus.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('sector_open_manage_sectors_button'),
            onPressed: onOpenManageSectors,
            icon: const Icon(Icons.add_business_rounded, size: 18),
            label: const Text(
              'Criar sala ou setor',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
