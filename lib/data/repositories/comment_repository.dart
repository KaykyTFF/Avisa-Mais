import '../../core/errors/app_exception.dart';
import '../models/comment_model.dart';
import '../models/user_model.dart';
import 'in_memory_issue_fixtures.dart';

/// Contrato do repositório de comentários de uma ocorrência.
abstract interface class CommentRepository {
  List<CommentModel> getCachedComments(String issueId);
  Future<List<CommentModel>> fetchComments(String issueId);
  Future<CommentModel> sendComment(String issueId, String content);
  Future<void> deleteComment(String issueId, String commentId);
}

/// Implementação em memória de [CommentRepository] para testes e modo offline.
class InMemoryCommentRepository implements CommentRepository {
  final Map<String, List<CommentModel>> _comments = {};
  final UserModel? Function()? _currentUserProvider;
  final String _defaultAuthorId;
  final String _defaultUserName;
  final String _defaultUserRole;
  final bool _defaultIsOfficial;

  InMemoryCommentRepository({
    bool seedDefaults = true,
    this._currentUserProvider,
    this._defaultAuthorId = 'usr_01',
    this._defaultUserName = 'Aluno IFPI',
    this._defaultUserRole = 'Aluno - Campus Teresina Central',
    this._defaultIsOfficial = false,
  }) {
    if (seedDefaults) {
      _comments.addAll(InMemoryIssueFixtures.buildDefaultComments());
    }
  }

  @override
  List<CommentModel> getCachedComments(String issueId) =>
      List.unmodifiable(_comments[issueId] ?? const <CommentModel>[]);

  @override
  Future<List<CommentModel>> fetchComments(String issueId) async =>
      getCachedComments(issueId);

  @override
  Future<CommentModel> sendComment(String issueId, String content) async {
    final cleaned = content.trim();
    if (cleaned.isEmpty) {
      throw AppException.validation(
        details: const ['Escreva um comentário antes de enviar.'],
      );
    }
    final activeUser = _currentUserProvider?.call();
    final userName = (activeUser?.name.trim().isNotEmpty ?? false)
        ? activeUser!.name.trim()
        : _defaultUserName;
    final campus = activeUser?.campus.trim() ?? '';
    final userRole = activeUser != null
        ? (campus.isNotEmpty ? campus : 'Comunidade IFPI')
        : _defaultUserRole;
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
      isOfficial: _defaultIsOfficial,
    );
    _comments.putIfAbsent(issueId, () => []).add(created);
    return created;
  }

  @override
  Future<void> deleteComment(String issueId, String commentId) async {
    final list = _comments[issueId];
    if (list == null) return;
    list.removeWhere((item) => item.id == commentId);
  }
}
