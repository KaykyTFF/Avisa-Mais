import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../../../widgets/manage_sectors_dialog.dart';
import '../../../widgets/report_content_dialog.dart';
import '../widgets/detail/change_status_dialog.dart';
import '../widgets/detail/edit_issue_dialog.dart';
import '../widgets/detail/issue_comments_section.dart';
import '../widgets/detail/issue_detail_header.dart';
import '../widgets/detail/issue_detail_vote_bar.dart';
import '../widgets/detail/issue_status_timeline.dart';
import '../widgets/detail/report_user_dialog.dart';

class IssueDetailScreen extends StatefulWidget {
  final String issueId;
  final bool isEmbedded;
  final bool showHeroHeader;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const IssueDetailScreen({
    super.key,
    required this.issueId,
    this.isEmbedded = false,
    this.showHeroHeader = true,
    this.onBack,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  final _issueViewModel = AppDependencies.instance.issueViewModel;
  final _statusViewModel = AppDependencies.instance.issueStatusViewModel;
  final _chatViewModel = AppDependencies.instance.issueChatViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;
  final _reportsViewModel = AppDependencies.instance.reportsViewModel;
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  late final Listenable _stateListenable = Listenable.merge([
    _issueViewModel,
    _statusViewModel,
    _chatViewModel,
    _authViewModel,
  ]);
  CommentModel? _replyingTo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _loadAll(); });
  }

  @override
  void didUpdateWidget(IssueDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.issueId == widget.issueId) return;
    _replyingTo = null;
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _loadAll(); });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() => Future.wait([
        _issueViewModel.loadIssueDetail(widget.issueId),
        _chatViewModel.loadComments(widget.issueId),
      ]);

  Future<void> _confirmDeleteIssue(IssueModel issue) async {
    if (!await showDeleteIssueDialog(context) || !mounted) return;
    final ok = await _issueViewModel.deleteIssue(issue.id);
    if (!mounted) return;
    if (!ok) {
      if (_issueViewModel.error != null) ErrorFeedback.showSnackBar(context, _issueViewModel.error!);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ocorrência excluída com sucesso.')));
    _navigateBack(result: true);
  }

  void _navigateBack({Object? result}) =>
      (widget.isEmbedded && widget.onBack != null) ? widget.onBack!() : Navigator.of(context).pop(result);

  Future<void> _handleVote(String issueId, {required bool isUpvote}) async {
    if (_authViewModel.currentUser?.isSectorManager ?? false) return;
    final ok = isUpvote ? await _issueViewModel.submitUpvote(issueId) : await _issueViewModel.submitDownvote(issueId);
    if (!mounted || ok) return;
    if (_issueViewModel.error != null) ErrorFeedback.showSnackBar(context, _issueViewModel.error!);
  }

  Future<void> _reportIssue(IssueModel issue) async {
    final ok = await showCreateReportDialog(
      context,
      targetType: 'ISSUE',
      targetId: issue.id,
      targetSummary: 'Ocorrência: ${issue.title}',
      onSubmit: _reportsViewModel.submitReport,
      getLastError: () => _reportsViewModel.error,
    );
    if (mounted && ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Denúncia enviada para análise da equipe.')),
      );
    }
  }

  Future<void> _reportUser({required String userId, required String userName}) => openReportUserDialog(
        context,
        targetUserId: userId,
        targetUserName: userName,
        onReport: (id, reason) => _authViewModel.reportUser(userId: id, reason: reason),
        getLastError: () => _authViewModel.error,
      );

  void _openManageSectors() => showManageSectorsDialog(
        context,
        listenable: _issueViewModel,
        getCampuses: () => _issueViewModel.campuses,
        getSectors: () => _issueViewModel.sectors,
        getSelectedCampusId: () => _issueViewModel.selectedCampusId,
        isLoading: () => _issueViewModel.isLoadingCatalog,
        onLoadAll: (id) => _issueViewModel.loadCampusesAndSectors(preferredCampusId: id),
        onSelectCampus: _issueViewModel.loadSectorsForCampus,
        onCreateSector: (cId, name) => _issueViewModel.createSector(campusId: cId, name: name),
        getLastError: () => _issueViewModel.error,
        preferredCampusId: _authViewModel.currentUser?.campusId,
      );

  void _startReply(CommentModel comment) {
    setState(() => _replyingTo = comment);
    _commentFocusNode.requestFocus();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    if (!_authViewModel.isLoggedIn) {
      ErrorFeedback.showMessage(context, title: 'Login necessário', message: 'Faça login para publicar comentários nesta ocorrência.', isError: true);
      return;
    }
    final payload = _replyingTo != null ? CommentModel.formatReplyContent(replyToName: _replyingTo!.userName, body: text) : text;
    final created = await _chatViewModel.sendComment(widget.issueId, payload);
    if (!mounted) return;
    if (created == null) {
      if (_chatViewModel.error != null) ErrorFeedback.showSnackBar(context, _chatViewModel.error!);
      return;
    }
    _commentController.clear();
    setState(() => _replyingTo = null);
    FocusScope.of(context).unfocus();
  }

  Future<void> _confirmDeleteComment(CommentModel comment) async {
    if (!await showDeleteCommentDialog(context) || !mounted) return;
    final ok = await _chatViewModel.deleteComment(widget.issueId, comment.id);
    if (!mounted) return;
    if (!ok && _chatViewModel.error != null) ErrorFeedback.showSnackBar(context, _chatViewModel.error!);
  }

  void _openNotifications() => widget.onNotificationsTap != null
      ? widget.onNotificationsTap!()
      : Navigator.of(context).pushNamed(AppRoutes.notifications);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: Container(color: AppColors.backgroundLight)),
          ListenableBuilder(
            listenable: _stateListenable,
            builder: (context, _) {
              final issue = _issueViewModel.getIssue(widget.issueId) ??
                  IssueModel(id: widget.issueId, title: 'Ocorrência', location: 'IFPI', status: 'Pendente', upvotes: 0, downvotes: 0);
              final comments = _chatViewModel.commentsFor(widget.issueId);
              final statusHistory = _issueViewModel.getStatusHistory(widget.issueId);
              final currentUser = _authViewModel.currentUser;
              final isSectorManager = currentUser?.isSectorManager ?? false;
              final canManage = canUserManageIssue(issue, isLoggedIn: _authViewModel.isLoggedIn, user: currentUser);
              final canChangeStatus = canUserChangeIssueStatus(isLoggedIn: _authViewModel.isLoggedIn, user: currentUser, issue: issue);
              final canReportIssue = _authViewModel.isLoggedIn && (issue.authorId?.isNotEmpty ?? false) && issue.authorId != currentUser?.id;
              final canReportIssueAuthor = isSectorManager && canReportIssue;

              return Column(
                children: [
                  if (widget.showHeroHeader)
                    AppHeroHeader(
                      key: const Key('issue_detail_hero_header'),
                      trailing: AppHeroNotificationButton(unreadCount: widget.unreadNotificationsCount, onTap: _openNotifications),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryYellow,
                      onRefresh: _loadAll,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.only(bottom: 110),
                        child: IssueDetailContentCard(
                          titleRow: AppPageTitleRow(
                            title: 'Ocorrência',
                            onBack: _navigateBack,
                            trailing: (canManage || canReportIssue)
                                ? IssueDetailOptionsMenu(
                                    isBusy: _issueViewModel.isSubmitting || _issueViewModel.isDeleting,
                                    onEdit: canManage ? () => openEditIssueDialog(context, issue: issue, viewModel: _issueViewModel) : null,
                                    onDelete: canManage ? () => _confirmDeleteIssue(issue) : null,
                                    onReportIssue: canReportIssue ? () => _reportIssue(issue) : null,
                                    onReportAuthor: canReportIssueAuthor
                                        ? () => _reportUser(userId: issue.authorId!, userName: issue.authorName ?? 'Usuário')
                                        : null,
                                  )
                                : null,
                          ),
                          isLoading: _issueViewModel.isLoadingDetail,
                          children: [
                            IssueDetailPhoto(issue: issue),
                            const SizedBox(height: 16),
                            IssueDetailInfoCard(issue: issue),
                            const SizedBox(height: 14),
                            IssueDetailVoteBar(
                              issue: issue,
                              commentsCount: comments.length,
                              canVote: !isSectorManager,
                              isVoting: _issueViewModel.isVoting(issue.id),
                              onUpvote: () => _handleVote(issue.id, isUpvote: true),
                              onDownvote: () => _handleVote(issue.id, isUpvote: false),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Divider(height: 1, color: AppColors.borderLight),
                            ),
                            if (statusHistory.isNotEmpty || canChangeStatus || isSectorManager) ...[
                              IssueStatusTimeline(
                                entries: statusHistory,
                                canChangeStatus: canChangeStatus,
                                isOtherSectorReadOnly: isSectorManager && !canChangeStatus,
                                isResolved: issue.statusCode == 'RESOLVED' || issue.status.toLowerCase().startsWith('resolv'),
                                isUpdatingStatus: _statusViewModel.isUpdating,
                                onMarkAsDone: () => markIssueAsDoneWithFeedback(context, issue: issue, viewModel: _statusViewModel, sectorName: currentUser?.sectorDisplayName ?? 'Setor'),
                                onChangeStatus: () => openChangeIssueStatusDialog(context, issue: issue, viewModel: _statusViewModel),
                              ),
                              const SizedBox(height: 18),
                            ],
                            IssueCommentsSection(
                              comments: comments,
                              commentController: _commentController,
                              commentFocusNode: _commentFocusNode,
                              replyingTo: _replyingTo,
                              issueAuthorName: issue.authorName,
                              onReplyComment: _startReply,
                              onCancelReply: () => setState(() => _replyingTo = null),
                              onSendComment: _sendComment,
                              onRefresh: () => _chatViewModel.loadComments(widget.issueId),
                              onDeleteComment: _confirmDeleteComment,
                              onReportAuthor: isSectorManager
                                  ? (c) {
                                      if (c.authorId != null) _reportUser(userId: c.authorId!, userName: c.userName);
                                    }
                                  : null,
                              currentUserId: currentUser?.id,
                              currentUserRole: currentUser?.role,
                              currentUserAvatarUrl: currentUser?.avatarUrl,
                              isLoggedIn: _authViewModel.isLoggedIn,
                              isLoading: _chatViewModel.isLoading,
                              isSending: _chatViewModel.isSending,
                              deletingCommentId: _chatViewModel.deletingCommentId,
                              errorMessage: _chatViewModel.state.hasError ? _chatViewModel.errorMessage : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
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
                isSectorMode: _authViewModel.currentUser?.isSectorManager ?? false,
                onHomeTap: () => Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
                onHistoryTap: () => Navigator.of(context).pushNamed(AppRoutes.history),
                onPlusTap: () => (_authViewModel.currentUser?.isSectorManager ?? false) ? _openManageSectors() : Navigator.of(context).pushNamed(AppRoutes.createIssue),
                onProfileTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
                onSettingsTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
              ),
            ),
        ],
      ),
    );
  }
}
