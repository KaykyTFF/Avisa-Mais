import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/comment_model.dart';

class IssueChatBubble extends StatelessWidget {
  final CommentModel comment;
  final bool isMine;
  final bool canDelete;
  final bool isDeleting;
  final VoidCallback? onDelete;

  const IssueChatBubble({
    super.key,
    required this.comment,
    required this.isMine,
    required this.canDelete,
    required this.isDeleting,
    this.onDelete,
  });

  static String formatTimestamp(DateTime raw) {
    final local = raw.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60) return 'Agora';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'há ${diff.inHours} h';
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = comment.isOfficial
        ? AppColors.primaryYellowSoft
        : (isMine ? AppColors.primaryYellowTint : AppColors.surfaceSubtle);
    final borderColor = comment.isOfficial
        ? AppColors.primaryYellow.withValues(alpha: 0.65)
        : (isMine
            ? AppColors.primaryYellow.withValues(alpha: 0.35)
            : AppColors.borderLight);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: Border.all(
            color: borderColor,
            width: comment.isOfficial ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: comment.isOfficial
                      ? AppColors.primaryYellow
                      : (isMine
                          ? AppColors.primaryYellowDark
                          : AppColors.textMuted),
                  child: Text(
                    comment.userName.isNotEmpty
                        ? comment.userName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isMine ? '${comment.userName} (Você)' : comment.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          if (comment.isOfficial) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryYellow,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Oficial',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        comment.userRole,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: comment.isOfficial
                              ? AppColors.primaryYellowDark
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  formatTimestamp(comment.createdAt),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                if (canDelete && onDelete != null) ...[
                  const SizedBox(width: 2),
                  isDeleting
                      ? const Padding(
                          padding: EdgeInsets.all(6),
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.redAccent,
                            ),
                          ),
                        )
                      : IconButton(
                          tooltip: 'Excluir mensagem',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          onPressed: onDelete,
                        ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              comment.content,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
