import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_exception.dart';
import 'error_message_mapper.dart';

/// Utilitário padronizado para exibição de pop-ups/toasts de feedback estilo app.
abstract final class ErrorFeedback {
  static void showSnackBar(BuildContext context, AppException error) {
    showMessage(
      context,
      message: error.userMessage,
      title: ErrorMessageMapper.toTitle(error),
      isError: true,
    );
  }

  static void showMessage(
    BuildContext context, {
    required String message,
    String? title,
    bool isError = true,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final accentColor = isError ? AppColors.error : AppColors.statusResolved;
    final badgeColor =
        isError ? AppColors.errorBg : AppColors.statusResolvedBg;
    final icon =
        isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          padding: EdgeInsets.zero,
          content: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  color: AppColors.cardBackground,
                  elevation: 8,
                  shadowColor: Colors.black.withValues(alpha: 0.16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: accentColor.withValues(alpha: 0.28),
                      width: 1.2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: accentColor, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (title != null && title.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      color: AppColors.textDark,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              Text(
                                message,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fechar aviso',
                          onPressed: messenger.hideCurrentSnackBar,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textLight,
                            size: 18,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  }
}
