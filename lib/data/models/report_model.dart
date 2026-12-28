/// Motivo padronizado de denúncia alinhado ao contrato de `/api/v1/reports`.
class ReportReasonOption {
  final String code;
  final String label;

  const ReportReasonOption({required this.code, required this.label});

  static const List<ReportReasonOption> all = [
    ReportReasonOption(code: 'OFFENSIVE', label: 'Linguagem ofensiva ou assédio'),
    ReportReasonOption(code: 'SPAM', label: 'Spam ou propaganda'),
    ReportReasonOption(code: 'MISINFORMATION', label: 'Informação falsa ou enganosa'),
    ReportReasonOption(code: 'INAPPROPRIATE', label: 'Conteúdo impróprio'),
    ReportReasonOption(code: 'DUPLICATE', label: 'Conteúdo duplicado'),
    ReportReasonOption(code: 'OTHER', label: 'Outro'),
  ];
}

/// Modelo imutável de uma denúncia de conteúdo ou usuário (`/api/v1/reports`).
class ReportModel {
  final String id;
  final String reporterId;
  final String reporterName;
  final String targetType;
  final String targetTypeLabel;
  final String targetId;
  final String reason;
  final String reasonLabel;
  final String description;
  final String status;
  final String statusLabel;
  final String actionTaken;
  final String actionTakenLabel;
  final String? moderatorId;
  final String? moderatorName;
  final String moderationNote;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReportModel({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.targetType,
    required this.targetTypeLabel,
    required this.targetId,
    required this.reason,
    required this.reasonLabel,
    this.description = '',
    required this.status,
    required this.statusLabel,
    this.actionTaken = 'NONE',
    this.actionTakenLabel = 'Nenhuma ação',
    this.moderatorId,
    this.moderatorName,
    this.moderationNote = '',
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isClosed => status == 'RESOLVED' || status == 'DISMISSED';
  bool get isOpen => status == 'OPEN';
  bool get isInReview => status == 'IN_REVIEW';

  ReportModel copyWith({
    String? status,
    String? statusLabel,
    String? actionTaken,
    String? actionTakenLabel,
    String? moderatorId,
    String? moderatorName,
    String? moderationNote,
    DateTime? resolvedAt,
    DateTime? updatedAt,
  }) {
    return ReportModel(
      id: id,
      reporterId: reporterId,
      reporterName: reporterName,
      targetType: targetType,
      targetTypeLabel: targetTypeLabel,
      targetId: targetId,
      reason: reason,
      reasonLabel: reasonLabel,
      description: description,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
      actionTaken: actionTaken ?? this.actionTaken,
      actionTakenLabel: actionTakenLabel ?? this.actionTakenLabel,
      moderatorId: moderatorId ?? this.moderatorId,
      moderatorName: moderatorName ?? this.moderatorName,
      moderationNote: moderationNote ?? this.moderationNote,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: _asString(json['id']),
      reporterId: _asString(json['reporterId']),
      reporterName: _asString(json['reporterName'], fallback: 'Usuário'),
      targetType: _asString(json['targetType']),
      targetTypeLabel: _asString(json['targetTypeLabel'], fallback: _asString(json['targetType'])),
      targetId: _asString(json['targetId']),
      reason: _asString(json['reason']),
      reasonLabel: _asString(json['reasonLabel'], fallback: _asString(json['reason'])),
      description: _asString(json['description']),
      status: _asString(json['status'], fallback: 'OPEN'),
      statusLabel: _asString(json['statusLabel'], fallback: 'Aberta'),
      actionTaken: _asString(json['actionTaken'], fallback: 'NONE'),
      actionTakenLabel: _asString(json['actionTakenLabel'], fallback: 'Nenhuma ação'),
      moderatorId: _asNullableString(json['moderatorId']),
      moderatorName: _asNullableString(json['moderatorName']),
      moderationNote: _asString(json['moderationNote']),
      resolvedAt: _parseDate(json['resolvedAt']),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'targetType': targetType,
      'targetTypeLabel': targetTypeLabel,
      'targetId': targetId,
      'reason': reason,
      'reasonLabel': reasonLabel,
      'description': description,
      'status': status,
      'statusLabel': statusLabel,
      'actionTaken': actionTaken,
      'actionTakenLabel': actionTakenLabel,
      if (moderatorId != null) 'moderatorId': moderatorId,
      if (moderatorName != null) 'moderatorName': moderatorName,
      'moderationNote': moderationNote,
      if (resolvedAt != null) 'resolvedAt': resolvedAt!.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static String _asString(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;

  static String? _asNullableString(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static DateTime? _parseDate(Object? value) =>
      value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;
}

/// Métricas agregadas da fila de moderação (`summary`).
class ReportQueueSummaryModel {
  final int total;
  final int open;
  final int inReview;
  final int resolved;
  final int dismissed;

  const ReportQueueSummaryModel({
    this.total = 0,
    this.open = 0,
    this.inReview = 0,
    this.resolved = 0,
    this.dismissed = 0,
  });

  int get pendingCount => open + inReview;

  factory ReportQueueSummaryModel.fromJson(Map<String, dynamic> json) {
    return ReportQueueSummaryModel(
      total: (json['total'] as num?)?.toInt() ?? 0,
      open: (json['open'] as num?)?.toInt() ?? 0,
      inReview: (json['inReview'] as num?)?.toInt() ?? 0,
      resolved: (json['resolved'] as num?)?.toInt() ?? 0,
      dismissed: (json['dismissed'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Resposta paginada da fila de moderação (`GET /api/v1/reports`).
class ReportModerationQueueModel {
  final ReportQueueSummaryModel summary;
  final List<ReportModel> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const ReportModerationQueueModel({
    required this.summary,
    required this.items,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.totalPages = 1,
  });

  factory ReportModerationQueueModel.fromJson(Map<String, dynamic> json) {
    final summaryRaw = json['summary'];
    final dataRaw = json['data'];
    final metaRaw = json['meta'];

    final summary = summaryRaw is Map<String, dynamic>
        ? ReportQueueSummaryModel.fromJson(summaryRaw)
        : const ReportQueueSummaryModel();
    final items = dataRaw is List<dynamic>
        ? dataRaw
            .whereType<Map<String, dynamic>>()
            .map(ReportModel.fromJson)
            .toList(growable: false)
        : const <ReportModel>[];
    final meta = metaRaw is Map<String, dynamic> ? metaRaw : const <String, dynamic>{};

    return ReportModerationQueueModel(
      summary: summary,
      items: List.unmodifiable(items),
      page: (meta['page'] as num?)?.toInt() ?? 1,
      limit: (meta['limit'] as num?)?.toInt() ?? 20,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
      totalPages: (meta['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
