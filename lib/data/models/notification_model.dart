/// Representa uma notificação individual entregue ao usuário autenticado.
class NotificationModel {
  final String id;
  final String type;
  final String title;
  final String message;
  final String? issueId;
  final String? recipientId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.issueId,
    this.recipientId,
    required this.isRead,
    this.readAt,
    required this.createdAt,
  });

  NotificationModel copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return NotificationModel(
      id: id,
      type: type,
      title: title,
      message: message,
      issueId: issueId,
      recipientId: recipientId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'type': final String type,
        'title': final String title,
        'message': final String message,
        'createdAt': final String createdAtRaw,
      } =>
        NotificationModel(
          id: id,
          type: type,
          title: title,
          message: message,
          issueId: json['issueId'] as String?,
          recipientId: json['recipientId'] as String?,
          isRead: json['isRead'] as bool? ?? json['readAt'] != null,
          readAt: json['readAt'] is String
              ? DateTime.tryParse(json['readAt'] as String)
              : null,
          createdAt: DateTime.tryParse(createdAtRaw) ?? DateTime.now().toUtc(),
        ),
      _ => throw const FormatException('Invalid Notification JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'message': message,
      if (issueId != null) 'issueId': issueId,
      if (recipientId != null) 'recipientId': recipientId,
      'isRead': isRead,
      if (readAt != null) 'readAt': readAt!.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

/// Página retornada por `GET /api/v1/notifications`.
class NotificationPageModel {
  final int unreadCount;
  final List<NotificationModel> items;
  final int total;

  const NotificationPageModel({
    required this.unreadCount,
    required this.items,
    required this.total,
  });

  factory NotificationPageModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    if (rawData is! List<dynamic>) {
      throw const FormatException('Missing data list in notifications response.');
    }
    final items = rawData
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList(growable: false);
    final meta = json['meta'];
    final total =
        meta is Map<String, dynamic> && meta['total'] is int ? meta['total'] as int : items.length;
    return NotificationPageModel(
      unreadCount: json['unreadCount'] is int ? json['unreadCount'] as int : 0,
      items: List.unmodifiable(items),
      total: total,
    );
  }
}
