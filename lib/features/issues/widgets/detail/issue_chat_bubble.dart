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
    final initial = comment.userName.trim().isNotEmpty
        ? comment.userName.trim()[0].toUpperCase()
        : 'U';
    final displayName =
        isMine ? '${comment.userName} (Você)' : comment.userName;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: isMine
                ? AppColors.primaryYellowSoft
                : AppColors.inputBackground,
            child: Text(
              initial,
              style: TextStyle(
                color: isMine ? AppColors.textWarmBrown : AppColors.textDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (comment.userRole.trim().isNotEmpty)
                            Text(
                              comment.userRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatTimestamp(comment.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textLight,
                      ),
                    ),
                    if (canDelete && onDelete != null) ...[
                      const SizedBox(width: 4),
                      isDeleting
                          ? const Padding(
                              padding: EdgeInsets.all(2),
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.redAccent,
                                ),
                              ),
                            )
                          : Tooltip(
                              message: 'Excluir comentário',
                              child: InkWell(
                                onTap: onDelete,
                                borderRadius: BorderRadius.circular(10),
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ),
                            ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  comment.content,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
