import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/comment_model.dart';
import '../../../data/repositories/comment_repository.dart';

/// ViewModel dedicado ao chat (comentários reais) de cada ocorrência.
class IssueChatViewModel extends SafeChangeNotifier {
  final CommentRepository _repository;
  ViewState<List<CommentModel>> _state;
  String? _activeIssueId;
  bool _isSending = false;
  String? _deletingCommentId;
  AppException? _actionError;

  IssueChatViewModel({required this._repository})
      : _state = const ViewState<List<CommentModel>>.initial(data: []);

  ViewState<List<CommentModel>> get state => _state;
  bool get isLoading => _state.isLoading;
  bool get isSending => _isSending;
  String? get deletingCommentId => _deletingCommentId;
  AppException? get error => _actionError ?? _state.error;
  String? get errorMessage => error?.userMessage;

  List<CommentModel> commentsFor(String issueId) =>
      _repository.getCachedComments(issueId);

  Future<void> loadComments(String issueId, {bool silent = false}) async {
    _activeIssueId = issueId;
    if (!silent) {
      _actionError = null;
      _emit(ViewState<List<CommentModel>>.loading(data: commentsFor(issueId)));
    }

    try {
      final fetched = await _repository.fetchComments(issueId);
      if (isDisposed || _activeIssueId != issueId) return;
      _emit(ViewState<List<CommentModel>>.success(fetched));
    } catch (error) {
      if (isDisposed || _activeIssueId != issueId) return;
      if (silent) return;
      final appError = AppException.fromError(error);
      _emit(
        ViewState<List<CommentModel>>.error(
          appError,
          data: commentsFor(issueId),
        ),
      );
    }
  }

  Future<CommentModel?> sendComment(String issueId, String content) async {
    final cleaned = content.trim();
    if (cleaned.isEmpty || _isSending) return null;

    _activeIssueId = issueId;
    _isSending = true;
    _actionError = null;
    safeNotifyListeners();

    try {
      final created = await _repository.sendComment(issueId, cleaned);
      _isSending = false;
      _emit(ViewState<List<CommentModel>>.success(commentsFor(issueId)));
      return created;
    } catch (error) {
      _isSending = false;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return null;
    }
  }

  Future<bool> deleteComment(String issueId, String commentId) async {
    if (_deletingCommentId != null) return false;

    _deletingCommentId = commentId;
    _actionError = null;
    safeNotifyListeners();

    try {
      await _repository.deleteComment(issueId, commentId);
      _deletingCommentId = null;
      _emit(ViewState<List<CommentModel>>.success(commentsFor(issueId)));
      return true;
    } catch (error) {
      _deletingCommentId = null;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return false;
    }
  }

  void clearError() {
    _actionError = null;
    if (!_state.hasError) {
      safeNotifyListeners();
      return;
    }
    final cached =
        _activeIssueId != null ? commentsFor(_activeIssueId!) : const <CommentModel>[];
    _emit(ViewState<List<CommentModel>>.initial(data: cached));
  }

  void _emit(ViewState<List<CommentModel>> nextState) {
    if (isDisposed) return;
    _state = nextState;
    safeNotifyListeners();
  }
}
