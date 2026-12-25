import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_header_bar.dart';
import '../widgets/detail/change_status_dialog.dart';
import '../widgets/detail/edit_issue_dialog.dart';
import '../widgets/detail/issue_comments_section.dart';
import '../widgets/detail/issue_detail_header.dart';
import '../widgets/detail/issue_detail_vote_bar.dart';
import '../widgets/detail/issue_status_timeline.dart';

class IssueDetailScreen extends StatefulWidget {
  final String issueId;
  final bool isEmbedded;
  final VoidCallback? onBack;

  const IssueDetailScreen({
    super.key,
    required this.issueId,
    this.isEmbedded = false,
    this.onBack,
  });

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  final _issueViewModel = AppDependencies.instance.issueViewModel;
  final _statusViewModel = AppDependencies.instance.issueStatusViewModel;
  final _chatViewModel = AppDependencies.instance.issueChatViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _chatPollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAll();
    });
    _chatPollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      unawaited(_chatViewModel.loadComments(widget.issueId, silent: true));
    });
  }

  @override
  void didUpdateWidget(IssueDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.issueId != widget.issueId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadAll();
      });
    }
  }

  @override
  void dispose() {
    _chatPollTimer?.cancel();
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _issueViewModel.loadIssueDetail(widget.issueId),
      _chatViewModel.loadComments(widget.issueId),
    ]);
  }

  Future<void> _confirmDeleteIssue(IssueModel issue) async {
    if (!await showDeleteIssueDialog(context) || !mounted) return;
    final ok = await _issueViewModel.deleteIssue(issue.id);
    if (!mounted) return;
    if (!ok) {
      if (_issueViewModel.error != null) ErrorFeedback.showSnackBar(context, _issueViewModel.error!);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ocorrência excluída com sucesso.')),
    );
    _navigateBack(result: true);
  }

  void _navigateBack({Object? result}) {
    if (widget.isEmbedded && widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).pop(result);
    }
  }

  Future<void> _handleVote(String issueId, {required bool isUpvote}) async {
    final ok = isUpvote
        ? await _issueViewModel.submitUpvote(issueId)
        : await _issueViewModel.submitDownvote(issueId);
    if (!mounted || ok) return;
    final error = _issueViewModel.error;
    if (error != null) ErrorFeedback.showSnackBar(context, error);
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final created = await _chatViewModel.sendComment(widget.issueId, text);
    if (!mounted) return;

    if (created == null) {
      final error = _chatViewModel.error;
      if (error != null) ErrorFeedback.showSnackBar(context, error);
      return;
    }

    _commentController.clear();
    FocusScope.of(context).unfocus();

    Future<void>.delayed(const Duration(milliseconds: 200), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _confirmDeleteComment(CommentModel comment) async {
    if (!await showDeleteCommentDialog(context) || !mounted) return;

    final ok = await _chatViewModel.deleteComment(widget.issueId, comment.id);
    if (!mounted) return;
    if (!ok && _chatViewModel.error != null) {
      ErrorFeedback.showSnackBar(context, _chatViewModel.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge([
      _issueViewModel,
      _chatViewModel,
      _authViewModel,
    ]);

    return Scaffold(
      backgroundColor:
          widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      appBar: widget.isEmbedded ? null : const AppHeaderBar(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: Container(color: AppColors.backgroundLight)),
          ListenableBuilder(
            listenable: listenable,
            builder: (context, _) {
              final issue = _issueViewModel.getIssue(widget.issueId) ??
                  IssueModel(
                    id: widget.issueId,
                    title: 'Ocorrência',
                    location: 'IFPI',
                    status: 'Pendente',
                    upvotes: 0,
                    downvotes: 0,
                  );
              final comments = _chatViewModel.commentsFor(widget.issueId);
              final statusHistory = _issueViewModel.getStatusHistory(widget.issueId);
              final currentUser = _authViewModel.currentUser;
              final canChangeStatus = canUserChangeIssueStatus(
                isLoggedIn: _authViewModel.isLoggedIn,
                user: currentUser,
              );

              return RefreshIndicator(
                color: AppColors.primaryYellow,
                onRefresh: _loadAll,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.borderLight),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            IssueDetailTopBar(
                              canManage: canUserManageIssue(
                                issue,
                                isLoggedIn: _authViewModel.isLoggedIn,
                                user: currentUser,
                              ),
                              isBusy: _issueViewModel.isSubmitting ||
                                  _issueViewModel.isDeleting,
                              onEdit: () => openEditIssueDialog(
                                context,
                                issue: issue,
                                viewModel: _issueViewModel,
                              ),
                              onDelete: () => _confirmDeleteIssue(issue),
                              onBack: _navigateBack,
                            ),
                            if (_issueViewModel.isLoadingDetail)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: LinearProgressIndicator(
                                  color: AppColors.primaryYellow,
                                  minHeight: 2.5,
                                ),
                              ),
                            const SizedBox(height: 14),
                            IssueDetailPhoto(issue: issue),
                            const SizedBox(height: 18),
                            IssueDetailInfoCard(issue: issue),
                            const SizedBox(height: 14),
                            IssueDetailVoteBar(
                              issue: issue,
                              commentsCount: comments.length,
                              isVoting: _issueViewModel.isVoting(issue.id),
                              onUpvote: () =>
                                  _handleVote(issue.id, isUpvote: true),
                              onDownvote: () =>
                                  _handleVote(issue.id, isUpvote: false),
                            ),
                            if (statusHistory.isNotEmpty || canChangeStatus) ...[
                              const SizedBox(height: 18),
                              IssueStatusTimeline(
                                entries: statusHistory,
                                canChangeStatus: canChangeStatus,
                                onChangeStatus: () => openChangeIssueStatusDialog(
                                  context,
                                  issue: issue,
                                  viewModel: _statusViewModel,
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            IssueCommentsSection(
                              comments: comments,
                              commentController: _commentController,
                              onSendComment: _sendComment,
                              onRefresh: () =>
                                  _chatViewModel.loadComments(widget.issueId),
                              onDeleteComment: _confirmDeleteComment,
                              currentUserId: currentUser?.id,
                              currentUserRole: currentUser?.role,
                              isLoggedIn: _authViewModel.isLoggedIn,
                              isLoading: _chatViewModel.isLoading,
                              isSending: _chatViewModel.isSending,
                              deletingCommentId:
                                  _chatViewModel.deletingCommentId,
                              errorMessage: _chatViewModel.state.hasError
                                  ? _chatViewModel.errorMessage
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (!widget.isEmbedded)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppBottomNavBar(
                currentTab: AppNavTab.none,
                onHomeTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.home,
                  (route) => false,
                ),
                onHistoryTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.history),
                onPlusTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.createIssue),
                onProfileTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.profile),
                onNotificationsTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.notifications),
              ),
            ),
        ],
      ),
    );
  }
}
