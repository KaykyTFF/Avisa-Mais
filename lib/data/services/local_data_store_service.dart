import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/logging/app_logger.dart';
import '../models/comment_model.dart';
import '../models/issue_model.dart';
import '../models/notification_model.dart';
import '../models/sector_model.dart';

/// Persistência local leve para ocorrências, comentários e salas/setores
/// no modo offline/local (Chrome Web, Mobile e Desktop).
abstract interface class LocalDataStoreService {
  Future<List<IssueModel>?> readIssues();
  Future<void> saveIssues(List<IssueModel> issues);
  Future<Map<String, List<CommentModel>>?> readComments();
  Future<void> saveComments(Map<String, List<CommentModel>> comments);
  Future<Map<String, List<SectorModel>>?> readCustomSectors();
  Future<void> saveCustomSectors(Map<String, List<SectorModel>> sectors);
  Future<Set<String>> readBannedUserIds();
  Future<void> saveBannedUserIds(Set<String> ids);
  Future<int> readDeletedIssuesCount();
  Future<void> saveDeletedIssuesCount(int count);
  Future<List<NotificationModel>?> readNotifications();
  Future<void> saveNotifications(List<NotificationModel> notifications);
}

class DeviceLocalDataStoreService implements LocalDataStoreService {
  static const String _issuesKey = 'avisa_mais_local_issues_v2';
  static const String _commentsKey = 'avisa_mais_local_comments_v2';
  static const String _sectorsKey = 'avisa_mais_local_sectors_v1';
  static const String _bannedKey = 'avisa_mais_local_banned_users_v1';
  static const String _deletedCountKey = 'avisa_mais_local_deleted_count_v1';
  static const String _notificationsKey = 'avisa_mais_local_notifications_v1';

  final FlutterSecureStorage _storage;

  DeviceLocalDataStoreService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<List<IssueModel>?> readIssues() async {
    final raw = await _read(_issuesKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return null;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(IssueModel.fromJson)
          .toList();
    } catch (error) {
      AppLogger.warning('Failed to decode local issues', tag: 'LocalStore', error: error);
      return null;
    }
  }

  @override
  Future<void> saveIssues(List<IssueModel> issues) => _write(
        _issuesKey,
        jsonEncode(issues.map((i) => i.toJson()).toList(growable: false)),
      );

  @override
  Future<Map<String, List<CommentModel>>?> readComments() async {
    final raw = await _read(_commentsKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final out = <String, List<CommentModel>>{};
      for (final entry in decoded.entries) {
        if (entry.value is! List<dynamic>) continue;
        out[entry.key] = (entry.value as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(CommentModel.fromJson)
            .toList();
      }
      return out;
    } catch (error) {
      AppLogger.warning('Failed to decode local comments', tag: 'LocalStore', error: error);
      return null;
    }
  }

  @override
  Future<void> saveComments(Map<String, List<CommentModel>> comments) {
    final payload = <String, dynamic>{
      for (final entry in comments.entries)
        entry.key: entry.value.map((c) => c.toJson()).toList(growable: false),
    };
    return _write(_commentsKey, jsonEncode(payload));
  }

  @override
  Future<Map<String, List<SectorModel>>?> readCustomSectors() async {
    final raw = await _read(_sectorsKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final out = <String, List<SectorModel>>{};
      for (final entry in decoded.entries) {
        if (entry.value is! List<dynamic>) continue;
        out[entry.key] = (entry.value as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(SectorModel.fromJson)
            .toList();
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveCustomSectors(Map<String, List<SectorModel>> sectors) {
    final payload = <String, dynamic>{
      for (final entry in sectors.entries)
        entry.key: entry.value.map((s) => s.toJson()).toList(growable: false),
    };
    return _write(_sectorsKey, jsonEncode(payload));
  }

  @override
  Future<Set<String>> readBannedUserIds() async {
    final raw = await _read(_bannedKey);
    if (raw == null) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      return decoded is List<dynamic>
          ? decoded.whereType<String>().toSet()
          : <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  @override
  Future<void> saveBannedUserIds(Set<String> ids) =>
      _write(_bannedKey, jsonEncode(ids.toList(growable: false)));

  @override
  Future<int> readDeletedIssuesCount() async => int.tryParse(await _read(_deletedCountKey) ?? '') ?? 0;

  @override
  Future<void> saveDeletedIssuesCount(int count) => _write(_deletedCountKey, '$count');

  @override
  Future<List<NotificationModel>?> readNotifications() async {
    final raw = await _read(_notificationsKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return null;
      return decoded.whereType<Map<String, dynamic>>().map(NotificationModel.fromJson).toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveNotifications(List<NotificationModel> notifications) => _write(
        _notificationsKey,
        jsonEncode(notifications.map((n) => n.toJson()).toList(growable: false)),
      );

  Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key);
      return (value != null && value.isNotEmpty) ? value : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error) {
      AppLogger.warning('Failed to write $key', tag: 'LocalStore', error: error);
    }
  }
}

/// Implementação em memória usada em testes automatizados isolados.
class InMemoryLocalDataStoreService implements LocalDataStoreService {
  List<IssueModel>? _issues;
  Map<String, List<CommentModel>>? _comments;
  Map<String, List<SectorModel>>? _sectors;
  Set<String> _banned = <String>{};
  int _deletedIssuesCount = 0;
  List<NotificationModel>? _notifications;

  @override
  Future<List<IssueModel>?> readIssues() async => _issues;

  @override
  Future<void> saveIssues(List<IssueModel> issues) async {
    _issues = List<IssueModel>.of(issues);
  }

  @override
  Future<Map<String, List<CommentModel>>?> readComments() async => _comments;

  @override
  Future<void> saveComments(Map<String, List<CommentModel>> comments) async {
    _comments = {
      for (final e in comments.entries) e.key: List<CommentModel>.of(e.value),
    };
  }

  @override
  Future<Map<String, List<SectorModel>>?> readCustomSectors() async => _sectors;

  @override
  Future<void> saveCustomSectors(Map<String, List<SectorModel>> sectors) async {
    _sectors = {
      for (final e in sectors.entries) e.key: List<SectorModel>.of(e.value),
    };
  }

  @override
  Future<Set<String>> readBannedUserIds() async => Set<String>.of(_banned);

  @override
  Future<void> saveBannedUserIds(Set<String> ids) async {
    _banned = Set<String>.of(ids);
  }

  @override
  Future<int> readDeletedIssuesCount() async => _deletedIssuesCount;

  @override
  Future<void> saveDeletedIssuesCount(int count) async {
    _deletedIssuesCount = count;
  }

  @override
  Future<List<NotificationModel>?> readNotifications() async => _notifications;

  @override
  Future<void> saveNotifications(List<NotificationModel> notifications) async {
    _notifications = List<NotificationModel>.of(notifications);
  }
}
