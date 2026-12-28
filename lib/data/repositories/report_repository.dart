import '../../core/errors/app_exception.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';

/// Contrato de acesso às denúncias e moderação de conteúdo (`/api/v1/reports`).
abstract interface class ReportRepository {
  Future<ReportModel> createReport({
    required String targetType,
    required String targetId,
    required String reason,
    String description = '',
  });

  Future<List<ReportModel>> fetchMyReports({
    String? status,
    String? targetType,
    int page = 1,
    int limit = 50,
  });

  Future<ReportModerationQueueModel> fetchModerationQueue({
    String? status,
    String? targetType,
    String? reason,
    int page = 1,
    int limit = 50,
  });

  Future<ReportModel> moderateReport({
    required String reportId,
    required String status,
    String action = 'NONE',
    String note = '',
  });
}

/// Implementação em memória de [ReportRepository] para testes e modo offline.
class InMemoryReportRepository implements ReportRepository {
  final UserModel? Function()? _currentUserProvider;
  final List<ReportModel> _reports = [];
  int _seq = 1;

  InMemoryReportRepository({
    this._currentUserProvider,
    List<ReportModel> initialReports = const [],
  }) {
    _reports.addAll(initialReports);
  }

  @override
  Future<ReportModel> createReport({
    required String targetType,
    required String targetId,
    required String reason,
    String description = '',
  }) async {
    final user = _currentUserProvider?.call();
    if (user == null) {
      throw const AppException(
        statusCode: 401,
        code: 'UNAUTHORIZED',
        message: 'Authentication required.',
      );
    }
    if (reason == 'OTHER' && description.trim().length < 5) {
      throw const AppException(
        statusCode: 400,
        code: 'DESCRIPTION_REQUIRED',
        message: 'Description is required when reason is OTHER.',
      );
    }
    final hasDuplicate = _reports.any(
      (r) =>
          r.reporterId == user.id &&
          r.targetType == targetType &&
          r.targetId == targetId &&
          !r.isClosed,
    );
    if (hasDuplicate) {
      throw const AppException(
        statusCode: 409,
        code: 'REPORT_ALREADY_OPEN',
        message: 'You already have an active report for this target.',
      );
    }

    final now = DateTime.now();
    final created = ReportModel(
      id: 'rep-${_seq++}',
      reporterId: user.id,
      reporterName: user.name,
      targetType: targetType,
      targetTypeLabel: _targetLabel(targetType),
      targetId: targetId,
      reason: reason,
      reasonLabel: _reasonLabel(reason),
      description: description.trim(),
      status: 'OPEN',
      statusLabel: 'Aberta',
      createdAt: now,
      updatedAt: now,
    );
    _reports.insert(0, created);
    return created;
  }

  @override
  Future<List<ReportModel>> fetchMyReports({
    String? status,
    String? targetType,
    int page = 1,
    int limit = 50,
  }) async {
    final user = _currentUserProvider?.call();
    if (user == null) {
      throw const AppException(
        statusCode: 401,
        code: 'UNAUTHORIZED',
        message: 'Authentication required.',
      );
    }
    return List.unmodifiable(
      _reports.where(
        (r) =>
            r.reporterId == user.id &&
            (status == null || r.status == status) &&
            (targetType == null || r.targetType == targetType),
      ),
    );
  }

  @override
  Future<ReportModerationQueueModel> fetchModerationQueue({
    String? status,
    String? targetType,
    String? reason,
    int page = 1,
    int limit = 50,
  }) async {
    final user = _currentUserProvider?.call();
    if (user == null || !user.canModerate) {
      throw const AppException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Insufficient permissions.',
      );
    }
    final filtered = _reports
        .where(
          (r) =>
              (status == null || r.status == status) &&
              (targetType == null || r.targetType == targetType) &&
              (reason == null || r.reason == reason),
        )
        .toList(growable: false);

    return ReportModerationQueueModel(
      summary: _buildSummary(),
      items: List.unmodifiable(filtered),
      page: page,
      limit: limit,
      total: filtered.length,
      totalPages: 1,
    );
  }

  @override
  Future<ReportModel> moderateReport({
    required String reportId,
    required String status,
    String action = 'NONE',
    String note = '',
  }) async {
    final user = _currentUserProvider?.call();
    if (user == null || !user.canModerate) {
      throw const AppException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Insufficient permissions.',
      );
    }
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      throw const AppException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Report not found.',
      );
    }
    final current = _reports[idx];
    if (current.isClosed) {
      throw const AppException(
        statusCode: 400,
        code: 'REPORT_ALREADY_CLOSED',
        message: 'Closed reports cannot be moderated again.',
      );
    }
    final now = DateTime.now();
    final updated = current.copyWith(
      status: status,
      statusLabel: _statusLabel(status),
      actionTaken: action,
      actionTakenLabel: _actionLabel(action),
      moderatorId: user.id,
      moderatorName: user.name,
      moderationNote: note.trim(),
      resolvedAt: (status == 'RESOLVED' || status == 'DISMISSED') ? now : null,
      updatedAt: now,
    );
    _reports[idx] = updated;
    return updated;
  }

  ReportQueueSummaryModel _buildSummary() {
    return ReportQueueSummaryModel(
      total: _reports.length,
      open: _reports.where((r) => r.status == 'OPEN').length,
      inReview: _reports.where((r) => r.status == 'IN_REVIEW').length,
      resolved: _reports.where((r) => r.status == 'RESOLVED').length,
      dismissed: _reports.where((r) => r.status == 'DISMISSED').length,
    );
  }

  static String _targetLabel(String code) => switch (code) {
        'ISSUE' => 'Ocorrência',
        'COMMENT' => 'Comentário',
        'USER' => 'Usuário',
        _ => code,
      };

  static String _reasonLabel(String code) {
    for (final opt in ReportReasonOption.all) {
      if (opt.code == code) return opt.label;
    }
    return code;
  }

  static String _statusLabel(String code) => switch (code) {
        'OPEN' => 'Aberta',
        'IN_REVIEW' => 'Em análise',
        'RESOLVED' => 'Resolvida',
        'DISMISSED' => 'Descartada',
        _ => code,
      };

  static String _actionLabel(String code) => switch (code) {
        'REMOVE_CONTENT' => 'Remover conteúdo',
        'SUSPEND_USER' => 'Suspender usuário',
        _ => 'Nenhuma ação',
      };
}
