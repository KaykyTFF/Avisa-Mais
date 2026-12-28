import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/report_model.dart';
import '../../../data/repositories/report_repository.dart';

/// ViewModel responsável por envio de denúncias, listagem pessoal e fila de moderação.
class ReportsViewModel extends SafeChangeNotifier {
  final ReportRepository _repository;
  final void Function(ReportModel moderated)? _onReportModerated;

  ViewState<List<ReportModel>> _queueState = const ViewState.initial();
  ViewState<List<ReportModel>> _myReportsState = const ViewState.initial();
  ReportQueueSummaryModel _summary = const ReportQueueSummaryModel();
  String? _statusFilter;
  String? _targetTypeFilter;
  bool _isSubmitting = false;
  String? _moderatingReportId;
  AppException? _actionError;

  ReportsViewModel({
    required this._repository,
    this._onReportModerated,
  });

  ViewState<List<ReportModel>> get queueState => _queueState;
  ViewState<List<ReportModel>> get myReportsState => _myReportsState;
  List<ReportModel> get queueReports => _queueState.data ?? const [];
  List<ReportModel> get myReports => _myReportsState.data ?? const [];
  ReportQueueSummaryModel get summary => _summary;
  int get pendingCount => _summary.pendingCount;
  String? get statusFilter => _statusFilter;
  String? get targetTypeFilter => _targetTypeFilter;
  bool get isLoadingQueue => _queueState.isLoading;
  bool get isLoadingMyReports => _myReportsState.isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get moderatingReportId => _moderatingReportId;
  AppException? get error => _actionError ?? _queueState.error ?? _myReportsState.error;
  String? get errorMessage => error?.userMessage;

  Future<void> loadModerationQueue({bool silent = false}) async {
    if (_queueState.isLoading) return;
    _actionError = null;
    if (!silent || _queueState.data == null) {
      _queueState = ViewState.loading(data: _queueState.data);
      safeNotifyListeners();
    }
    try {
      final result = await _repository.fetchModerationQueue(
        status: _statusFilter,
        targetType: _targetTypeFilter,
      );
      _summary = result.summary;
      _queueState = ViewState.success(result.items);
    } catch (err) {
      _queueState = ViewState.error(
        AppException.fromError(err),
        data: _queueState.data,
      );
    } finally {
      safeNotifyListeners();
    }
  }

  Future<void> setStatusFilter(String? status) async {
    if (_statusFilter == status) return;
    _statusFilter = status;
    safeNotifyListeners();
    await loadModerationQueue();
  }

  Future<void> setTargetTypeFilter(String? targetType) async {
    if (_targetTypeFilter == targetType) return;
    _targetTypeFilter = targetType;
    safeNotifyListeners();
    await loadModerationQueue();
  }

  Future<void> clearFilters() async {
    if (_statusFilter == null && _targetTypeFilter == null) return;
    _statusFilter = null;
    _targetTypeFilter = null;
    safeNotifyListeners();
    await loadModerationQueue();
  }

  Future<void> loadMyReports() async {
    if (_myReportsState.isLoading) return;
    _actionError = null;
    _myReportsState = ViewState.loading(data: _myReportsState.data);
    safeNotifyListeners();
    try {
      final items = await _repository.fetchMyReports();
      _myReportsState = ViewState.success(items);
    } catch (err) {
      _myReportsState = ViewState.error(
        AppException.fromError(err),
        data: _myReportsState.data,
      );
    } finally {
      safeNotifyListeners();
    }
  }

  Future<ReportModel?> submitReport({
    required String targetType,
    required String targetId,
    required String reason,
    String description = '',
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionError = null;
    safeNotifyListeners();
    try {
      final created = await _repository.createReport(
        targetType: targetType,
        targetId: targetId,
        reason: reason,
        description: description,
      );
      final currentMine = _myReportsState.data ?? const <ReportModel>[];
      _myReportsState = ViewState.success([created, ...currentMine]);
      return created;
    } catch (err) {
      _actionError = AppException.fromError(err);
      return null;
    } finally {
      _isSubmitting = false;
      safeNotifyListeners();
    }
  }

  Future<ReportModel?> moderateReport({
    required String reportId,
    required String status,
    String action = 'NONE',
    String note = '',
  }) async {
    if (_moderatingReportId != null) return null;
    _moderatingReportId = reportId;
    _actionError = null;
    safeNotifyListeners();
    try {
      final updated = await _repository.moderateReport(
        reportId: reportId,
        status: status,
        action: action,
        note: note,
      );
      _onReportModerated?.call(updated);
      await loadModerationQueue(silent: true);
      return updated;
    } catch (err) {
      _actionError = AppException.fromError(err);
      return null;
    } finally {
      _moderatingReportId = null;
      safeNotifyListeners();
    }
  }

  void clear() {
    _queueState = const ViewState.initial();
    _myReportsState = const ViewState.initial();
    _summary = const ReportQueueSummaryModel();
    _statusFilter = null;
    _targetTypeFilter = null;
    _actionError = null;
    _isSubmitting = false;
    _moderatingReportId = null;
    safeNotifyListeners();
  }
}
