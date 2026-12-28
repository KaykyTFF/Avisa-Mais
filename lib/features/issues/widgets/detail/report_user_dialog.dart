import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';

/// Modal de confirmação para responsáveis de setor denunciarem um perfil
/// (excluindo o usuário automaticamente do aplicativo).
Future<bool> openReportUserDialog(
  BuildContext context, {
  required String targetUserId,
  required String targetUserName,
  required Future<bool> Function(String userId, String reason) onReport,
  AppException? Function()? getLastError,
}) async {
  final reasonController = TextEditingController();
  final confirmed = await showDialog<bool>(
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
              Icons.flag_rounded,
              size: 19,
              color: AppColors.error,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Denunciar perfil',
              style: TextStyle(
                fontSize: 17,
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ao denunciar "$targetUserName", a conta será excluída automaticamente do aplicativo e todas as sessões serão encerradas.',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('report_user_reason_input'),
              controller: reasonController,
              maxLines: 2,
              maxLength: 300,
              decoration: InputDecoration(
                hintText: 'Motivo (opcional, ex.: conteúdo falso ou spam)',
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          key: const Key('confirm_report_user_button'),
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text(
            'Denunciar e excluir',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  final reason = reasonController.text.trim();
  reasonController.dispose();
  if (confirmed != true || !context.mounted) return false;

  final ok = await onReport(targetUserId, reason);
  if (!context.mounted) return false;
  if (!ok) {
    final err = getLastError?.call();
    if (err != null) ErrorFeedback.showSnackBar(context, err);
    return false;
  }

  ErrorFeedback.showMessage(
    context,
    title: 'Perfil excluído',
    message: 'O perfil de "$targetUserName" foi denunciado e removido do aplicativo.',
    isError: false,
  );
  return true;
}
