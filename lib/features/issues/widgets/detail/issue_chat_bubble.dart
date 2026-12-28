import 'dart:convert';
import 'dart:typed_data';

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
  final bool canReportAuthor;
  final bool isDeleting;
  final String? avatarUrl;
  final String? defaultReplyTo;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onReportAuthor;

  const IssueChatBubble({
    super.key,
    required this.comment,
    required this.isMine,
    required this.canDelete,
    this.canReportAuthor = false,
    required this.isDeleting,
    this.avatarUrl,
    this.defaultReplyTo,
    this.onReply,
    this.onDelete,
    this.onReportAuthor,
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

    final resolvedAvatar = (avatarUrl?.trim().isNotEmpty ?? false)
        ? avatarUrl!.trim()
        : comment.userAvatarUrl?.trim();
    final roleUpper = comment.authorRole?.toUpperCase();
    final isVerifiedSector = comment.isOfficial || roleUpper == 'STAFF' || roleUpper == 'ADMIN';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommentAvatar(initial: initial, isMine: isMine, avatarUrl: resolvedAvatar),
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
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textDark),
                      ),
                    ),
                    if (isVerifiedSector) ...[
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'Setor verificado',
                        child: Icon(
                          Icons.verified_rounded,
                          key: Key('comment_verified_badge_${comment.id}'),
                          size: 15,
                          color: AppColors.primaryYellow,
                        ),
                      ),
                    ],
                    const SizedBox(width: 5),
                    Text(
                      '· ${formatTimestamp(comment.createdAt)}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textLight),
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
                if (onReply != null ||
                    (canReportAuthor && onReportAuthor != null) ||
                    (canDelete && onDelete != null)) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (onReply != null)
                        InkWell(
                          onTap: onReply,
                          borderRadius: BorderRadius.circular(10),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.reply_rounded, size: 14, color: AppColors.textMuted),
                                SizedBox(width: 4),
                                Text('Responder', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (canReportAuthor && onReportAuthor != null)
                        Tooltip(
                          message: 'Denunciar perfil',
                          child: InkWell(
                            key: Key('report_comment_author_${comment.id}'),
                            onTap: onReportAuthor,
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.all(3),
                              child: Icon(Icons.flag_outlined, size: 16, color: AppColors.error),
                            ),
                          ),
                        ),
                      if (canDelete && onDelete != null) ...[
                        const SizedBox(width: 4),
                        isDeleting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.redAccent),
                              )
                            : Tooltip(
                                message: 'Excluir comentário',
                                child: InkWell(
                                  onTap: onDelete,
                                  borderRadius: BorderRadius.circular(10),
                                  child: const Padding(
                                    padding: EdgeInsets.all(3),
                                    child: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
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

class _CommentAvatar extends StatelessWidget {
  final String initial;
  final bool isMine;
  final String? avatarUrl;

  const _CommentAvatar({required this.initial, required this.isMine, this.avatarUrl});

  Widget _fallback() => Center(
        child: Text(
          initial,
          style: TextStyle(color: isMine ? AppColors.textWarmBrown : AppColors.textDark, fontSize: 13, fontWeight: FontWeight.w800),
        ),
      );

  Widget _buildImage(String raw) {
    if (raw.startsWith('data:image/')) {
      final comma = raw.indexOf(',');
      if (comma > 0 && comma < raw.length - 1) {
        try {
          final Uint8List bytes = base64Decode(raw.substring(comma + 1));
          return Image.memory(bytes, key: const Key('comment_avatar_image'), width: 34, height: 34, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => _fallback());
        } catch (_) {
          return _fallback();
        }
      }
    }
    return Image.network(raw, key: const Key('comment_avatar_image'), width: 34, height: 34, fit: BoxFit.cover, errorBuilder: (_, _, _) => _fallback());
  }

  @override
  Widget build(BuildContext context) {
    final bg = isMine ? AppColors.primaryYellowSoft : AppColors.inputBackground;
    final clean = avatarUrl?.trim() ?? '';
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: ClipOval(child: clean.isNotEmpty ? _buildImage(clean) : _fallback()),
    );
  }
}
