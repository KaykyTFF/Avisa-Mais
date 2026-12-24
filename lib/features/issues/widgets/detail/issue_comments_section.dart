import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/comment_model.dart';
import 'issue_chat_bubble.dart';

class IssueCommentsSection extends StatelessWidget {
  final List<CommentModel> comments;
  final TextEditingController commentController;
  final VoidCallback onSendComment;
  final VoidCallback? onRefresh;
  final ValueChanged<CommentModel>? onDeleteComment;
  final String? currentUserId;
  final String? currentUserRole;
  final bool isLoggedIn;
  final bool isLoading;
  final bool isSending;
  final String? deletingCommentId;
  final String? errorMessage;

  const IssueCommentsSection({
    super.key,
    required this.comments,
    required this.commentController,
    required this.onSendComment,
    this.onRefresh,
    this.onDeleteComment,
    this.currentUserId,
    this.currentUserRole,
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        const SizedBox(height: 14),
        if (isLoading && comments.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryYellow),
            ),
          )
        else if (errorMessage != null && comments.isEmpty)
          _buildErrorBox()
        else if (comments.isEmpty)
          _buildEmptyBox()
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: comments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final comment = comments[index];
              final isMine =
                  currentUserId != null && comment.authorId == currentUserId;
              return IssueChatBubble(
                comment: comment,
                isMine: isMine,
                canDelete: _canDelete(comment),
                isDeleting: deletingCommentId == comment.id,
                onDelete: onDeleteComment != null
                    ? () => onDeleteComment!(comment)
                    : null,
              );
            },
          ),
        const SizedBox(height: 18),
        _buildComposer(),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(
          Icons.forum_rounded,
          color: AppColors.primaryYellowDark,
          size: 20,
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Chat da Ocorrência',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'Atualizar chat',
            icon: const Icon(
              Icons.refresh_rounded,
              size: 19,
              color: AppColors.textMuted,
            ),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            onPressed: isLoading ? null : onRefresh,
          ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryYellowSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${comments.length} msgs',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryYellowDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyBox() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 38,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 8),
          Text(
            'Nenhuma mensagem no chat ainda.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Seja o primeiro a enviar uma atualização!',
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
            errorMessage ?? 'Não foi possível carregar o chat.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF991B1B),
            ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isLoggedIn)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Text(
              'Faça login para enviar mensagens no chat.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderLight, width: 1.2),
          ),
          padding: const EdgeInsets.only(left: 16, right: 6, top: 4, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  enabled: !isSending,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Escreva uma mensagem no chat...',
                    hintStyle: TextStyle(
                      color: AppColors.textLight,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onSubmitted: (_) {
                    if (!isSending) onSendComment();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: isSending
                    ? AppColors.primaryYellow.withValues(alpha: 0.6)
                    : AppColors.primaryYellow,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: isSending ? null : onSendComment,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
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
