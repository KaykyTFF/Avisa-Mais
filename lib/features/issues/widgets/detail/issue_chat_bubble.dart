import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/comment_model.dart';

/// Banner compacto exibido acima do campo de comentário ao responder alguém.
class IssueCommentReplyBanner extends StatelessWidget {
  final String targetName;
  final VoidCallback? onCancel;

  const IssueCommentReplyBanner({
    super.key,
    required this.targetName,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Row(
        children: [
          const Icon(Icons.reply_rounded, size: 14, color: AppColors.textYellowLink),
          const SizedBox(width: 5),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Respondendo a ',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                children: [
                  TextSpan(
                    text: targetName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textYellowLink,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tooltip(
            message: 'Cancelar resposta',
            child: InkWell(
              onTap: onCancel,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 15, color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class IssueChatBubble extends StatelessWidget {
  final CommentModel comment;
  final bool isMine;
  final bool canDelete;
  final bool isDeleting;
  final String? defaultReplyTo;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;

  const IssueChatBubble({
    super.key,
    required this.comment,
    required this.isMine,
    required this.canDelete,
    required this.isDeleting,
    this.defaultReplyTo,
    this.onReply,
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
    final replyTarget = comment.replyToName ??
        (defaultReplyTo != null &&
                defaultReplyTo!.trim().isNotEmpty &&
                defaultReplyTo!.trim() != comment.userName.trim()
            ? defaultReplyTo!.trim()
            : null);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: isMine
                ? AppColors.primaryYellowSoft
                : AppColors.inputBackground,
            child: Text(
              initial,
              style: TextStyle(
                color: isMine ? AppColors.textWarmBrown : AppColors.textDark,
                fontSize: 13,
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
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '· ${formatTimestamp(comment.createdAt)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
                if (comment.userRole.trim().isNotEmpty)
                  Text(
                    comment.userRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                if (replyTarget != null) ...[
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      text: 'Respondendo a ',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                      children: [
                        TextSpan(
                          text: replyTarget,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textYellowLink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  comment.displayContent,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                    height: 1.45,
                  ),
                ),
                if (onReply != null || (canDelete && onDelete != null)) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (onReply != null)
                        InkWell(
                          onTap: onReply,
                          borderRadius: BorderRadius.circular(10),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.reply_rounded,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Responder',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (canDelete && onDelete != null) ...[
                        const Spacer(),
                        isDeleting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.redAccent,
                                ),
                              )
                            : Tooltip(
                                message: 'Excluir comentário',
                                child: InkWell(
                                  onTap: onDelete,
                                  borderRadius: BorderRadius.circular(10),
                                  child: const Padding(
                                    padding: EdgeInsets.all(3),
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
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
