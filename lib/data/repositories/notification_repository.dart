import '../models/notification_model.dart';

/// Contrato do repositório de notificações do usuário autenticado.
abstract interface class NotificationRepository {
  Future<NotificationPageModel> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 50,
  });

  Future<NotificationModel> markAsRead(String notificationId);

  Future<int> markAllAsRead();
}

/// Implementação local em memória para testes isolados e modo offline.
class InMemoryNotificationRepository implements NotificationRepository {
  final List<NotificationModel> _items;

  InMemoryNotificationRepository({List<NotificationModel>? seedItems})
      : _items = List<NotificationModel>.of(seedItems ?? _defaultNotifications());

  static List<NotificationModel> _defaultNotifications() {
    final now = DateTime.now().toUtc();
    return [
      NotificationModel(
        id: 'notif_1',
        type: 'STATUS_CHANGED',
        title: 'Status da ocorrência atualizado',
        message: 'Sua ocorrência "Datashow quebrado" mudou para Resolvido.',
        issueId: '1',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 15)),
      ),
      NotificationModel(
        id: 'notif_2',
        type: 'NEW_COMMENT',
        title: 'Resposta oficial da equipe',
        message: 'Suporte TI IFPI: Cabo HDMI substituído com sucesso!',
        issueId: '1',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationModel(
        id: 'notif_3',
        type: 'NEW_UPVOTE',
        title: 'Sua ocorrência recebeu um apoio',
        message: 'Alguém apoiou a ocorrência "Ar condicionado danificado".',
        issueId: '2',
        isRead: true,
        readAt: now.subtract(const Duration(hours: 4)),
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  @override
  Future<NotificationPageModel> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 50,
  }) async {
    final unread = _items.where((n) => !n.isRead).length;
    final filtered = unreadOnly ? _items.where((n) => !n.isRead).toList() : _items;
    return NotificationPageModel(
      unreadCount: unread,
      items: List.unmodifiable(filtered),
      total: filtered.length,
    );
  }

  @override
  Future<NotificationModel> markAsRead(String notificationId) async {
    final idx = _items.indexWhere((n) => n.id == notificationId);
    if (idx == -1) throw const FormatException('Notification not found.');
    final updated = _items[idx].copyWith(
      isRead: true,
      readAt: _items[idx].readAt ?? DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    return updated;
  }

  @override
  Future<int> markAllAsRead() async {
    final now = DateTime.now().toUtc();
    var count = 0;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true, readAt: now);
        count++;
      }
    }
    return count;
  }
}
