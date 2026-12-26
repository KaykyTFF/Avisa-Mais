import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Exibe o estado vazio ou de erro na lista de notificações.
class NotificationEmptyStateView extends StatelessWidget {
  final bool hasError;
  final String? errorMessage;
  final bool unreadOnly;
  final VoidCallback onRetry;

  const NotificationEmptyStateView({
    super.key,
    required this.hasError,
    this.errorMessage,
    required this.unreadOnly,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(
            hasError ? Icons.cloud_off_rounded : Icons.notifications_off_outlined,
            size: 56,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            hasError
                ? (errorMessage ?? 'Não foi possível carregar as notificações.')
                : (unreadOnly
                    ? 'Você não possui notificações não lidas.'
                    : 'Nenhuma notificação por enquanto.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: AppColors.textDark),
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primaryYellow),
              label: const Text(
                'Tentar novamente',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Exibe o convite de login na tela de notificações para usuários visitantes.
class NotificationGuestStateView extends StatelessWidget {
  final VoidCallback onLoginTap;

  const NotificationGuestStateView({
    super.key,
    required this.onLoginTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          Icons.notifications_paused_outlined,
          size: 58,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 12),
        Text(
          'Entre na sua conta para acompanhar alertas sobre suas ocorrências.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: onLoginTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text('Entrar na conta'),
        ),
      ],
    );
  }
}
