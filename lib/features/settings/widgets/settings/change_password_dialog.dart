import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';

Future<void> showChangePasswordDialog(
  BuildContext context, {
  required Future<bool> Function(String currentPassword, String newPassword)
      onSubmitPassword,
  required AppException? Function() getLastError,
}) async {
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  var isSubmitting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset_rounded, color: AppColors.primaryYellowDark),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Alterar Senha',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PasswordField(
                controller: currentPasswordController,
                label: 'Senha atual',
                icon: Icons.lock_outline_rounded,
              ),
              const SizedBox(height: 12),
              _PasswordField(
                controller: newPasswordController,
                label: 'Nova senha (mín. 8 caracteres)',
                icon: Icons.key_rounded,
              ),
              const SizedBox(height: 12),
              _PasswordField(
                controller: confirmPasswordController,
                label: 'Confirmar nova senha',
                icon: Icons.check_rounded,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: isSubmitting
                ? null
                : () async {
                    final currentPwd = currentPasswordController.text;
                    final newPwd = newPasswordController.text;
                    final confirmPwd = confirmPasswordController.text;

                    if (currentPwd.isEmpty ||
                        newPwd.length < 8 ||
                        newPwd != confirmPwd) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Preencha a senha atual e informe uma nova senha (mín. 8 caracteres) igual à confirmação.',
                          ),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    setDialogState(() => isSubmitting = true);
                    final ok = await onSubmitPassword(currentPwd, newPwd);
                    if (!ctx.mounted) return;
                    setDialogState(() => isSubmitting = false);

                    if (!ok) {
                      final error = getLastError();
                      if (error != null && context.mounted) {
                        ErrorFeedback.showSnackBar(context, error);
                      }
                      return;
                    }

                    Navigator.of(ctx).pop();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Senha alterada com sucesso!'),
                        backgroundColor: AppColors.statusResolved,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Salvar Senha',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
    ),
  );

  currentPasswordController.dispose();
  newPasswordController.dispose();
  confirmPasswordController.dispose();
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;

  const _PasswordField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.inputBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
