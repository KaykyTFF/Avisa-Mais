import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/comment_model.dart';
import 'issue_chat_bubble.dart';

class IssueCommentsSection extends StatelessWidget {
  final List<CommentModel> comments;
  final TextEditingController commentController;
  final FocusNode? commentFocusNode;
  final VoidCallback onSendComment;
  final VoidCallback? onRefresh;
  final ValueChanged<CommentModel>? onReplyComment;
  final VoidCallback? onCancelReply;
  final CommentModel? replyingTo;
  final String? issueAuthorName;
  final ValueChanged<CommentModel>? onDeleteComment;
  final ValueChanged<CommentModel>? onReportAuthor;
  final String? currentUserId;
  final String? currentUserRole;
  final String? currentUserAvatarUrl;
  final bool isLoggedIn;
  final bool isLoading;
  final bool isSending;
  final String? deletingCommentId;
  final String? errorMessage;

  const IssueCommentsSection({
    super.key,
    required this.comments,
    required this.commentController,
    this.commentFocusNode,
    required this.onSendComment,
    this.onRefresh,
    this.onReplyComment,
    this.onCancelReply,
    this.replyingTo,
    this.issueAuthorName,
    this.onDeleteComment,
    this.onReportAuthor,
    this.currentUserId,
    this.currentUserRole,
    this.currentUserAvatarUrl,
    this.isLoggedIn = true,
    this.isLoading = false,
    this.isSending = false,
    this.deletingCommentId,
    this.errorMessage,
  });

  bool _canDelete(CommentModel comment) {
    if (!isLoggedIn || onDeleteComment == null) return false;
    final role = currentUserRole?.toUpperCase();
    if (role == 'STAFF' || role == 'ADMIN') return true;
    return currentUserId != null && comment.authorId == currentUserId;
  }

  bool _canReportAuthor(CommentModel comment) {
    if (!isLoggedIn || onReportAuthor == null) return false;
    final role = currentUserRole?.toUpperCase();
    if (role != 'STAFF' && role != 'ADMIN') return false;
    final authorId = comment.authorId?.trim();
    if (authorId == null || authorId.isEmpty || authorId == currentUserId) return false;
    return !comment.isOfficial;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        const SizedBox(height: 12),
        _buildComposer(),
        const SizedBox(height: 10),
        if (isLoading && comments.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryYellow),
            ),
          )
        else if (errorMessage != null && comments.isEmpty)
          _buildErrorBox()
        else if (comments.isEmpty)
          _buildEmptyBox()
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < comments.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, color: AppColors.borderLight),
                IssueChatBubble(
                  comment: comments[i],
                  isMine: currentUserId != null &&
                      comments[i].authorId == currentUserId,
                  avatarUrl: (currentUserId != null &&
                          comments[i].authorId == currentUserId)
                      ? (currentUserAvatarUrl ?? comments[i].userAvatarUrl)
                      : comments[i].userAvatarUrl,
                  canDelete: _canDelete(comments[i]),
                  canReportAuthor: _canReportAuthor(comments[i]),
                  isDeleting: deletingCommentId == comments[i].id,
                  defaultReplyTo: issueAuthorName,
                  onReply: onReplyComment != null ? () => onReplyComment!(comments[i]) : null,
                  onDelete: onDeleteComment != null ? () => onDeleteComment!(comments[i]) : null,
                  onReportAuthor: onReportAuthor != null ? () => onReportAuthor!(comments[i]) : null,
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildHeader() {
    final countLabel = comments.length == 1
        ? '1 comentário'
        : '${comments.length} comentários';

    return Row(
      children: [
        const Icon(
          Icons.mode_comment_outlined,
          color: AppColors.textYellowLink,
          size: 19,
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Comentários',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'Atualizar comentários',
            icon: const Icon(
              Icons.refresh_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: EdgeInsets.zero,
            onPressed: isLoading ? null : onRefresh,
          ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primaryYellowSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            countLabel,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textWarmBrown,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyBox() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(Icons.mode_comment_outlined, size: 28, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(
            'Nenhum comentário ainda.',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 2),
          Text(
            'Seja o primeiro a comentar nesta ocorrência!',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBox() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Column(
        children: [
          Text(
            errorMessage ?? 'Não foi possível carregar os comentários.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF991B1B)),
          ),
          if (onRefresh != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComposer() {
    final target = replyingTo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isLoggedIn)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Text(
              'Faça login para comentar nesta ocorrência.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
            ),
          ),
        if (target != null)
          IssueCommentReplyBanner(
            targetName: target.userName,
            onCancel: onCancelReply,
          ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.only(left: 14, right: 6, top: 4, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  focusNode: commentFocusNode,
                  enabled: !isSending,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: target != null
                        ? 'Responder a ${target.userName}...'
                        : 'Escreva um comentário...',
                    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  onSubmitted: (_) {
                    if (!isSending) onSendComment();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Publicar comentário',
                child: Material(
                  color: isSending
                      ? AppColors.primaryYellow.withValues(alpha: 0.6)
                      : AppColors.primaryYellow,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: isSending ? null : onSendComment,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(8.5),
                      child: isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
