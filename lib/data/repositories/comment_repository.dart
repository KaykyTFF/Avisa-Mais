import 'dart:async';

import '../../core/errors/app_exception.dart';
import '../models/comment_model.dart';
import '../models/user_model.dart';
import '../services/local_data_store_service.dart';
import 'in_memory_issue_fixtures.dart';

/// Contrato do repositório de comentários de uma ocorrência.
abstract interface class CommentRepository {
  List<CommentModel> getCachedComments(String issueId);
  Future<List<CommentModel>> fetchComments(String issueId);
  Future<CommentModel> sendComment(String issueId, String content);
  Future<void> deleteComment(String issueId, String commentId);
}

/// Implementação em memória + persistência local opcional de [CommentRepository].
class InMemoryCommentRepository implements CommentRepository {
  final Map<String, List<CommentModel>> _comments = {};
  final LocalDataStoreService _store;
  final UserModel? Function()? _currentUserProvider;
  final void Function(String issueId, CommentModel comment)? _onCommentCreated;
  final String _defaultAuthorId;
  final String _defaultUserName;
  final String _defaultUserRole;
  final bool _defaultIsOfficial;
  bool _hydrated = false;

  InMemoryCommentRepository({
    bool seedDefaults = true,
    LocalDataStoreService? localStore,
    this._currentUserProvider,
    this._onCommentCreated,
    this._defaultAuthorId = 'usr_01',
    this._defaultUserName = 'Aluno IFPI',
    this._defaultUserRole = 'Aluno - Campus Paulistana',
    this._defaultIsOfficial = false,
  }) : _store = localStore ?? InMemoryLocalDataStoreService() {
    if (seedDefaults) {
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
    }
  }

  Future<void> _hydrate() async {
    if (_hydrated) return;
    _hydrated = true;
    final persisted = await _store.readComments();
    if (persisted != null) {
      _comments
        ..clear()
        ..addAll(persisted);
    }
  }

  @override
  List<CommentModel> getCachedComments(String issueId) =>
      List.unmodifiable(_comments[issueId] ?? const <CommentModel>[]);

  @override
  Future<List<CommentModel>> fetchComments(String issueId) async {
    await _hydrate();
    return getCachedComments(issueId);
  }

  @override
  Future<CommentModel> sendComment(String issueId, String content) async {
    await _hydrate();
    final cleaned = content.trim();
    if (cleaned.isEmpty) {
      throw AppException.validation(
        details: const ['Escreva um comentário antes de enviar.'],
      );
    }
    final activeUser = _currentUserProvider?.call();
    final isManager = activeUser?.isSectorManager ?? false;
    final userName = (activeUser?.name.trim().isNotEmpty ?? false)
        ? activeUser!.name.trim()
        : _defaultUserName;
    final campus = activeUser?.campus.trim() ?? '';
    final userRole = activeUser == null
        ? _defaultUserRole
        : isManager
            ? 'Responsável • ${activeUser.sectorDisplayName}'
            : (campus.isNotEmpty ? campus : 'Comunidade IFPI');
    final created = CommentModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      issueId: issueId,
      authorId: activeUser?.id ?? _defaultAuthorId,
      userName: userName,
      userRole: userRole,
      userAvatarUrl: activeUser?.avatarUrl,
      authorRole: activeUser?.role ?? (_defaultIsOfficial ? 'STAFF' : 'STUDENT'),
      content: cleaned,
      createdAt: DateTime.now().toUtc(),
      isOfficial: isManager || _defaultIsOfficial,
    );
    _comments.putIfAbsent(issueId, () => []).add(created);
    await _store.saveComments(_comments);
    _onCommentCreated?.call(issueId, created);
    return created;
  }

  @override
  Future<void> deleteComment(String issueId, String commentId) async {
    await _hydrate();
    final list = _comments[issueId];
    if (list == null) return;
    list.removeWhere((item) => item.id == commentId);
    unawaited(_store.saveComments(_comments));
  }
}
