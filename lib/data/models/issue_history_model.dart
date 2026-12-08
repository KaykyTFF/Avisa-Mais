import 'issue_model.dart';

/// Métricas agregadas do histórico de demandas retornadas por `/api/v1/issues/history`.
class IssueHistoryMetricsModel {
  final int total;
  final int resolved;
  final int inProgress;
  final int pending;
  final int totalUpvotes;

  const IssueHistoryMetricsModel({
    required this.total,
    required this.resolved,
    required this.inProgress,
    required this.pending,
    required this.totalUpvotes,
  });

  static const IssueHistoryMetricsModel empty = IssueHistoryMetricsModel(
    total: 0,
    resolved: 0,
    inProgress: 0,
    pending: 0,
    totalUpvotes: 0,
  );

  factory IssueHistoryMetricsModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'total': final int total,
        'resolved': final int resolved,
        'inProgress': final int inProgress,
        'pending': final int pending,
        'totalUpvotes': final int totalUpvotes,
      } =>
        IssueHistoryMetricsModel(
          total: total,
          resolved: resolved,
          inProgress: inProgress,
          pending: pending,
          totalUpvotes: totalUpvotes,
        ),
      _ => throw const FormatException('Invalid IssueHistoryMetrics JSON.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'resolved': resolved,
      'inProgress': inProgress,
      'pending': pending,
      'totalUpvotes': totalUpvotes,
    };
  }
}

/// Página de histórico de demandas combinando métricas agregadas e itens filtrados.
class IssueHistoryPageModel {
  final IssueHistoryMetricsModel metrics;
  final List<IssueModel> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const IssueHistoryPageModel({
    required this.metrics,
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory IssueHistoryPageModel.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'];
    final rawData = json['data'];
    final rawMeta = json['meta'];
    if (rawMetrics is! Map<String, dynamic> ||
        rawData is! List<dynamic> ||
        rawMeta is! Map<String, dynamic>) {
      throw const FormatException('Invalid IssueHistoryPage JSON.');
    }

    return IssueHistoryPageModel(
      metrics: IssueHistoryMetricsModel.fromJson(rawMetrics),
      items: rawData
          .whereType<Map<String, dynamic>>()
          .map(IssueModel.fromJson)
          .toList(growable: false),
      page: rawMeta['page'] is int ? rawMeta['page'] as int : 1,
      limit: rawMeta['limit'] is int ? rawMeta['limit'] as int : 20,
      total: rawMeta['total'] is int ? rawMeta['total'] as int : rawData.length,
      totalPages:
          rawMeta['totalPages'] is int ? rawMeta['totalPages'] as int : 1,
    );
  }
}

/// Registro individual da linha do tempo de status de uma ocorrência.
class IssueStatusHistoryModel {
  final String id;
  final String? fromStatus;
  final String? fromStatusLabel;
  final String toStatus;
  final String toStatusLabel;
  final String changedById;
  final String changedByName;
  final String note;
  final DateTime createdAt;

  const IssueStatusHistoryModel({
    required this.id,
    this.fromStatus,
    this.fromStatusLabel,
    required this.toStatus,
    required this.toStatusLabel,
    required this.changedById,
    required this.changedByName,
    required this.note,
    required this.createdAt,
  });

  factory IssueStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'toStatus': final String toStatus,
        'toStatusLabel': final String toStatusLabel,
        'changedById': final String changedById,
        'changedByName': final String changedByName,
        'createdAt': final String createdAtRaw,
      } =>
        IssueStatusHistoryModel(
          id: id,
          fromStatus: json['fromStatus'] as String?,
          fromStatusLabel: json['fromStatusLabel'] as String?,
          toStatus: toStatus,
          toStatusLabel: toStatusLabel,
          changedById: changedById,
          changedByName: changedByName,
          note: json['note'] is String ? json['note'] as String : '',
          createdAt: DateTime.parse(createdAtRaw),
        ),
      _ => throw const FormatException('Invalid IssueStatusHistory JSON.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (fromStatus != null) 'fromStatus': fromStatus,
      if (fromStatusLabel != null) 'fromStatusLabel': fromStatusLabel,
      'toStatus': toStatus,
      'toStatusLabel': toStatusLabel,
      'changedById': changedById,
      'changedByName': changedByName,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
