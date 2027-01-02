import 'dart:async';

import '../models/notification_model.dart';
import '../models/push_device_model.dart';
import '../models/user_model.dart';
import '../services/local_data_store_service.dart';

/// Contrato do repositório de notificações do usuário autenticado.
abstract interface class NotificationRepository {
  Future<NotificationPageModel> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 50,
  });

  Future<NotificationModel> markAsRead(String notificationId);

  Future<int> markAllAsRead();

  Future<PushDeviceModel> registerPushDevice({
    required String token,
    required String platform,
    String deviceName = '',
  });

  Future<bool> unregisterPushDevice(String token);
}

/// Implementação local em memória + persistência opcional de [NotificationRepository].
class InMemoryNotificationRepository implements NotificationRepository {
  final List<NotificationModel> _items;
  final Map<String, PushDeviceModel> _devices = <String, PushDeviceModel>{};
  final LocalDataStoreService _store;
  final UserModel? Function()? _currentUserProvider;
  bool _hydrated = false;

  InMemoryNotificationRepository({
    List<NotificationModel>? seedItems,
    bool seedDefaults = true,
    LocalDataStoreService? localStore,
    this._currentUserProvider,
  })  : _store = localStore ?? InMemoryLocalDataStoreService(),
        _items = List<NotificationModel>.of(
          seedItems ?? (seedDefaults ? _defaultNotifications() : const []),
        );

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

  Future<void> _hydrate() async {
    if (_hydrated) return;
    _hydrated = true;
    final persisted = await _store.readNotifications();
    if (persisted != null) {
      _items
        ..clear()
        ..addAll(persisted);
    }
  }

  void _persist() => unawaited(_store.saveNotifications(_items));

  bool _belongsToActiveUser(NotificationModel item) {
    final uid = _currentUserProvider?.call()?.id;
    if (uid == null || item.recipientId == null) return true;
    return item.recipientId == uid;
  }

  Future<void> pushNotification(NotificationModel notification) async {
    await _hydrate();
    _items.insert(0, notification);
    if (_items.length > 200) _items.removeRange(200, _items.length);
    await _store.saveNotifications(_items);
  }

  @override
  Future<NotificationPageModel> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 50,
  }) async {
    await _hydrate();
    final scoped = _items.where(_belongsToActiveUser).toList(growable: false);
    final unread = scoped.where((n) => !n.isRead).length;
    final filtered = unreadOnly ? scoped.where((n) => !n.isRead).toList(growable: false) : scoped;
    return NotificationPageModel(
      unreadCount: unread,
      items: List.unmodifiable(filtered),
      total: filtered.length,
    );
  }

  @override
  Future<NotificationModel> markAsRead(String notificationId) async {
    await _hydrate();
    final idx = _items.indexWhere((n) => n.id == notificationId && _belongsToActiveUser(n));
    if (idx == -1) throw const FormatException('Notification not found.');
    final updated = _items[idx].copyWith(
      isRead: true,
      readAt: _items[idx].readAt ?? DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    _persist();
    return updated;
  }

  @override
  Future<int> markAllAsRead() async {
    await _hydrate();
    final now = DateTime.now().toUtc();
    var count = 0;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead && _belongsToActiveUser(_items[i])) {
        _items[i] = _items[i].copyWith(isRead: true, readAt: now);
        count++;
      }
    }
    if (count > 0) _persist();
    return count;
  }

  @override
  Future<PushDeviceModel> registerPushDevice({
    required String token,
    required String platform,
    String deviceName = '',
  }) async {
    final now = DateTime.now().toUtc();
    final preview = token.length <= 12
        ? '***'
        : '${token.substring(0, 6)}...${token.substring(token.length - 4)}';
    final existing = _devices[token];
    final device = PushDeviceModel(
      id: existing?.id ?? 'dev_${_devices.length + 1}',
      platform: platform,
      deviceName: deviceName,
      tokenPreview: preview,
      isActive: true,
      lastSeenAt: now,
      createdAt: existing?.createdAt ?? now,
    );
    _devices[token] = device;
    return device;
  }

  @override
  Future<bool> unregisterPushDevice(String token) async {
    return _devices.remove(token) != null;
  }
}
