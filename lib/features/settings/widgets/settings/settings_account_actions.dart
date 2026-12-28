import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Bloco de ações de conta em Configurações:
/// Encerrar Sessão (sólido) e ações secundárias vazadas com contorno fino
/// (Suspender Conta e Excluir Conta).
class SettingsAccountActions extends StatelessWidget {
  final bool isLoggedIn;
  final bool isBusy;
  final bool canManageAccountLifecycle;
  final VoidCallback onLogout;
  final VoidCallback onSuspendAccount;
  final VoidCallback onDeleteAccount;

  const SettingsAccountActions({
    super.key,
    required this.isLoggedIn,
    required this.isBusy,
    this.canManageAccountLifecycle = true,
    required this.onLogout,
    required this.onSuspendAccount,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SolidActionButton(
          key: const Key('settings_logout_button'),
          icon: Icons.logout_rounded,
          label: isLoggedIn ? 'Encerrar Sessão' : 'Voltar para tela de Login',
          backgroundColor: AppColors.textDark,
          onPressed: isBusy ? null : onLogout,
        ),
        if (isLoggedIn && canManageAccountLifecycle) ...[
          const SizedBox(height: 10),
          _OutlinedActionButton(
            key: const Key('settings_suspend_account_button'),
            icon: Icons.pause_circle_outline_rounded,
            label: 'Suspender Conta',
            foregroundColor: AppColors.textDark,
            borderColor: AppColors.textDark.withValues(alpha: 0.28),
            onPressed: isBusy ? null : onSuspendAccount,
          ),
          const SizedBox(height: 10),
          _OutlinedActionButton(
            key: const Key('settings_delete_account_button'),
            icon: Icons.delete_forever_rounded,
            label: 'Excluir Conta',
            foregroundColor: AppColors.error,
            borderColor: AppColors.error.withValues(alpha: 0.45),
            onPressed: isBusy ? null : onDeleteAccount,
          ),
        ],
      ],
    );
  }
}

class _SolidActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final VoidCallback? onPressed;

  const _SolidActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 19, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }
}

class _OutlinedActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foregroundColor;
  final Color borderColor;
  final VoidCallback? onPressed;

  const _OutlinedActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.foregroundColor,
    required this.borderColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 19, color: foregroundColor),
      label: Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: foregroundColor,
        side: BorderSide(color: borderColor, width: 1),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }
}

void showSuspendAccountDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.primaryYellowSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pause_circle_outline_rounded,
              size: 19,
              color: AppColors.primaryYellow,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Suspender conta',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
      content: const Text(
        'Sua conta ficará temporariamente desativada e todas as sessões serão encerradas. Seus registros serão preservados até uma reativação pelo suporte.',
        style: TextStyle(fontSize: 13.5, color: AppColors.textMuted, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          key: const Key('confirm_suspend_account_button'),
          onPressed: () {
            Navigator.of(ctx).pop();
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Suspender', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}

void showDeleteAccountDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.errorBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delete_forever_rounded,
              size: 19,
              color: AppColors.error,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Excluir conta',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
      content: const Text(
        'Esta ação é permanente: seus dados pessoais (nome, e-mail, matrícula e foto) serão anonimizados conforme a LGPD e você será desconectado.',
        style: TextStyle(fontSize: 13.5, color: AppColors.textMuted, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          key: const Key('confirm_delete_account_button'),
          onPressed: () {
            Navigator.of(ctx).pop();
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Excluir', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}
