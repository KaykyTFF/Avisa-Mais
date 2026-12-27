import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class FeedSectionHeader extends StatelessWidget {
  final bool isSectorManager;
  final VoidCallback? onManageSectors;
  final VoidCallback? onViewAll;

  const FeedSectionHeader({
    super.key,
    required this.isSectorManager,
    this.onManageSectors,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Text(
            'Ocorrências Recentes',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (isSectorManager && onManageSectors != null) ...[
          OutlinedButton.icon(
            key: const Key('feed_manage_sectors_button'),
            onPressed: onManageSectors,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textDark,
              side: BorderSide(color: AppColors.textDark.withValues(alpha: 0.2)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_business_outlined, size: 15),
            label: const Text(
              'Sala/Setor',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 4),
        ],
        if (onViewAll != null)
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
            ),
            child: const Text(
              'Ver todas',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

class FeedEmptyState extends StatelessWidget {
  final bool hasError;
  final String? errorMessage;
  final bool hasAnyFilterOrSearch;
  final VoidCallback onRetry;
  final VoidCallback onResetAll;

  const FeedEmptyState({
    super.key,
    required this.hasError,
    this.errorMessage,
    required this.hasAnyFilterOrSearch,
    required this.onRetry,
    required this.onResetAll,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              hasError
                  ? Icons.cloud_off_rounded
                  : (hasAnyFilterOrSearch
                      ? Icons.search_off_rounded
                      : Icons.campaign_outlined),
              size: 54,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              hasError
                  ? (errorMessage ?? 'Não foi possível carregar as ocorrências')
                  : (hasAnyFilterOrSearch
                      ? 'Nenhuma ocorrência encontrada'
                      : 'Nenhuma ocorrência publicada ainda'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!hasError && !hasAnyFilterOrSearch) ...[
              const SizedBox(height: 6),
              Text(
                'Toque no botão + abaixo para registrar a primeira ocorrência.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
            ],
            if (hasError) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: AppColors.primaryYellowDark),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Tentar novamente', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ] else if (hasAnyFilterOrSearch) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onResetAll,
                style: TextButton.styleFrom(foregroundColor: AppColors.primaryYellowDark),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Limpar filtros', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
