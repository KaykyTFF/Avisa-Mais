import '../../../core/errors/app_exception.dart';
import '../../../core/state/safe_change_notifier.dart';
import '../../../core/state/view_state.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/repositories/notification_repository.dart';

/// ViewModel de notificações com contador de não lidas, filtro e marcação de leitura.
class NotificationsViewModel extends SafeChangeNotifier {
  final NotificationRepository _repository;

  ViewState<List<NotificationModel>> _state =
      const ViewState<List<NotificationModel>>.initial(data: []);
  int _unreadCount = 0;
  bool _unreadOnly = false;
  bool _isMarkingAll = false;
  AppException? _actionError;

  NotificationsViewModel({required this._repository});

  ViewState<List<NotificationModel>> get state => _state;
  List<NotificationModel> get notifications => _state.data ?? const [];
  int get unreadCount => _unreadCount;
  bool get unreadOnly => _unreadOnly;
  bool get isLoading => _state.isLoading;
  bool get isMarkingAll => _isMarkingAll;
  AppException? get error => _actionError ?? _state.error;
  String? get errorMessage => error?.userMessage;

  Future<void> loadNotifications({bool silent = false}) async {
    if (_state.isLoading) return;
    _actionError = null;
    if (!silent) {
      _emit(ViewState<List<NotificationModel>>.loading(data: notifications));
    }
    try {
      final page = await _repository.fetchNotifications(unreadOnly: _unreadOnly);
      _unreadCount = page.unreadCount;
      _emit(ViewState<List<NotificationModel>>.success(page.items));
    } catch (error) {
      final appError = AppException.fromError(error);
      if (silent) {
        _actionError = appError;
        safeNotifyListeners();
      } else {
        _emit(ViewState<List<NotificationModel>>.error(appError, data: notifications));
      }
    }
  }

  Future<void> setUnreadOnly(bool value) async {
    if (_unreadOnly == value) return;
    _unreadOnly = value;
    safeNotifyListeners();
    await loadNotifications();
  }

  Future<bool> markAsRead(String notificationId) async {
    final current = List<NotificationModel>.of(notifications);
    final idx = current.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && current[idx].isRead) return true;

    _actionError = null;
    try {
      final updated = await _repository.markAsRead(notificationId);
      if (idx != -1) {
        if (_unreadOnly) {
          current.removeAt(idx);
        } else {
          current[idx] = updated;
        }
      }
      if (_unreadCount > 0) _unreadCount -= 1;
      _emit(ViewState<List<NotificationModel>>.success(List.unmodifiable(current)));
      return true;
    } catch (error) {
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    if (_isMarkingAll || _unreadCount == 0) return true;
    _isMarkingAll = true;
    _actionError = null;
    safeNotifyListeners();
    try {
      await _repository.markAllAsRead();
      final now = DateTime.now().toUtc();
      final next = _unreadOnly
          ? const <NotificationModel>[]
          : notifications
              .map((n) => n.isRead ? n : n.copyWith(isRead: true, readAt: now))
              .toList(growable: false);
      _unreadCount = 0;
      _isMarkingAll = false;
      _emit(ViewState<List<NotificationModel>>.success(next));
      return true;
    } catch (error) {
      _isMarkingAll = false;
      _actionError = AppException.fromError(error);
      safeNotifyListeners();
      return false;
    }
  }

  void clear() {
    _unreadCount = 0;
    _unreadOnly = false;
    _actionError = null;
    _emit(const ViewState<List<NotificationModel>>.initial(data: []));
  }

  void _emit(ViewState<List<NotificationModel>> next) {
    if (isDisposed) return;
    _state = next;
    safeNotifyListeners();
  }
}
