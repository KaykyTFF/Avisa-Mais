import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../data/models/issue_status_change_model.dart';
import '../../../data/repositories/issue_status_repository.dart';

/// ViewModel dedicado à alteração de status de ocorrências (`STAFF`/`ADMIN`).
class IssueStatusViewModel extends SafeChangeNotifier {
  final IssueStatusRepository _repository;
  final void Function(IssueStatusChangeResultModel result)? _onStatusApplied;

  bool _isUpdating = false;
  AppException? _error;

  IssueStatusViewModel({
    required this._repository,
    this._onStatusApplied,
  });

  bool get isUpdating => _isUpdating;
  AppException? get error => _error;
  String? get errorMessage => _error?.userMessage;

  Future<IssueStatusChangeResultModel?> changeStatus({
    required String issueId,
    required String status,
    String note = '',
  }) async {
    if (_isUpdating) return null;
    _isUpdating = true;
    _error = null;
    safeNotifyListeners();

    try {
      final result = await _repository.changeStatus(
        issueId: issueId,
        status: status,
        note: note,
      );
      _isUpdating = false;
      _onStatusApplied?.call(result);
      safeNotifyListeners();
      return result;
    } catch (error) {
      _isUpdating = false;
      _error = AppException.fromError(error);
      safeNotifyListeners();
      return null;
    }
  }
}
