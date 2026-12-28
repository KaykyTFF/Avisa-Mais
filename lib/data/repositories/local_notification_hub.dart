import 'dart:async';

import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import 'local_sector_accounts.dart';
import 'notification_repository.dart';

/// Gera e persiste notificações locais em tempo real para alunos e setores
/// (nova ocorrência no setor, comentário, mudança de status, apoio e exclusão).
class LocalNotificationHub {
  final InMemoryNotificationRepository _repository;
  final UserModel? Function() _currentUserProvider;
  void Function()? onNotificationsUpdated;
  int _seq = 0;

  LocalNotificationHub({
    required this._repository,
    required this._currentUserProvider,
    this.onNotificationsUpdated,
  });

  String _nextId() => 'notif_${DateTime.now().microsecondsSinceEpoch}_${++_seq}';

  Future<void> _emit({
    required String recipientId,
    required String type,
    required String title,
    required String message,
    String? issueId,
  }) async {
    await _repository.pushNotification(
      NotificationModel(
        id: _nextId(),
        type: type,
        title: title,
        message: message,
        issueId: issueId,
        recipientId: recipientId,
        isRead: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    onNotificationsUpdated?.call();
  }

  void notifyIssueCreated(IssueModel issue) {
    final authorName = (issue.authorName?.trim().isNotEmpty ?? false)
        ? issue.authorName!.trim()
        : 'Um aluno';
    for (final account in LocalSectorAccounts.accounts) {
      if (account.id == issue.authorId || !account.managesIssueSector(issue)) {
        continue;
      }
      unawaited(
        _emit(
          recipientId: account.id,
          type: 'SYSTEM',
          title: 'Nova ocorrência no seu setor',
          message: '$authorName abriu "${issue.title}".',
          issueId: issue.id,
        ),
      );
    }
  }

  void notifyStatusChanged(IssueModel issue, IssueStatusHistoryModel entry) {
    final authorId = issue.authorId;
    if (authorId == null || authorId.isEmpty || authorId == entry.changedById) {
      return;
    }
    unawaited(
      _emit(
        recipientId: authorId,
        type: 'STATUS_CHANGED',
        title: 'Status da ocorrência atualizado',
        message:
            'Sua ocorrência "${issue.title}" mudou para ${entry.toStatusLabel}.',
        issueId: issue.id,
      ),
    );
  }

  void notifyCommentCreated(IssueModel? issue, CommentModel comment) {
    if (issue == null) return;
    final preview = comment.displayContent.length > 120
        ? '${comment.displayContent.substring(0, 120)}...'
        : comment.displayContent;
    final authorId = issue.authorId;
    if (authorId != null && authorId.isNotEmpty && authorId != comment.authorId) {
      unawaited(
        _emit(
          recipientId: authorId,
          type: 'NEW_COMMENT',
          title: comment.isOfficial
              ? 'Resposta do setor'
              : 'Novo comentário na sua ocorrência',
          message: '${comment.userName}: $preview',
          issueId: issue.id,
        ),
      );
    }
    if (!comment.isOfficial) {
      for (final account in LocalSectorAccounts.accounts) {
        if (account.id == comment.authorId ||
            account.id == authorId ||
            !account.managesIssueSector(issue)) {
          continue;
        }
        unawaited(
          _emit(
            recipientId: account.id,
            type: 'NEW_COMMENT',
            title: 'Novo comentário no seu setor',
            message: '${comment.userName} comentou em "${issue.title}": $preview',
            issueId: issue.id,
          ),
        );
      }
    }
  }

  void notifyIssueUpvoted(IssueModel issue) {
    if (!issue.userUpvoted) return;
    final actor = _currentUserProvider();
    final authorId = issue.authorId;
    if (authorId == null || authorId.isEmpty || authorId == actor?.id) return;
    final actorName = (actor?.name.trim().isNotEmpty ?? false)
        ? actor!.name.trim()
        : 'Alguém';
    unawaited(
      _emit(
        recipientId: authorId,
        type: 'NEW_UPVOTE',
        title: 'Sua ocorrência recebeu um apoio',
        message: '$actorName apoiou a ocorrência "${issue.title}".',
        issueId: issue.id,
      ),
    );
  }

  void notifyIssueDeleted(IssueModel issue) {
    final actor = _currentUserProvider();
    final authorId = issue.authorId;
    if (actor == null ||
        !actor.isSectorManager ||
        authorId == null ||
        authorId.isEmpty ||
        authorId == actor.id) {
      return;
    }
    unawaited(
      _emit(
        recipientId: authorId,
        type: 'SYSTEM',
        title: 'Ocorrência removida pelo setor',
        message:
            '${actor.sectorDisplayName} removeu a ocorrência "${issue.title}".',
      ),
    );
  }
}
