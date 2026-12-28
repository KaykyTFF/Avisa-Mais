import 'issue_model.dart';

/// Estatísticas reais das ocorrências publicadas pelo usuário.
class UserIssueStatsModel {
  static const int defaultMaxActiveIssues = 3;

  final int publishedCount;
  final int activeCount;
  final int resolvedCount;
  final int deletedCount;
  final int maxActive;
  final int upvotesCount;
  final int downvotesCount;

  const UserIssueStatsModel({
    this.publishedCount = 0,
    this.activeCount = 0,
    this.resolvedCount = 0,
    this.deletedCount = 0,
    this.maxActive = defaultMaxActiveIssues,
    this.upvotesCount = 0,
    this.downvotesCount = 0,
  });

  int get availableSlots => (maxActive - activeCount).clamp(0, maxActive);
  bool get hasReachedActiveLimit => availableSlots <= 0;

  factory UserIssueStatsModel.fromUserJson(Map<String, dynamic> json) {
    final maxVal = json['maxActiveIssues'] is num
        ? (json['maxActiveIssues'] as num).toInt()
        : defaultMaxActiveIssues;
    final published = (json['publishedIssuesCount'] as num?)?.toInt() ?? 0;
    final active = (json['activeIssuesCount'] as num?)?.toInt() ?? 0;
    final resolved = (json['resolvedIssuesCount'] as num?)?.toInt() ??
        (published - active).clamp(0, published);
    return UserIssueStatsModel(
      publishedCount: published,
      activeCount: active,
      resolvedCount: resolved,
      deletedCount: (json['deletedIssuesCount'] as num?)?.toInt() ?? 0,
      maxActive: maxVal > 0 ? maxVal : defaultMaxActiveIssues,
      upvotesCount: (json['receivedUpvotesCount'] as num?)?.toInt() ?? 0,
      downvotesCount: (json['receivedDownvotesCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Calcula estatísticas ao vivo a partir das ocorrências carregadas na sessão
  /// ou usa as agregações do servidor antes do primeiro carregamento do feed.
  static UserIssueStatsModel computeForUser({
    required UserModel? user,
    required List<IssueModel> issues,
    int deletedIssuesCount = 0,
    bool preferLiveIssues = false,
  }) {
    final serverDeleted = user?.issueStats?.deletedCount ?? 0;
    final effectiveDeleted =
        deletedIssuesCount > serverDeleted ? deletedIssuesCount : serverDeleted;
    if (!preferLiveIssues && user?.issueStats != null) {
      return user!.issueStats!;
    }
    final isManager = user?.isSectorManager ?? false;
    final uid = user?.id;
    final scoped = isManager
        ? issues
        : (uid == null
            ? const <IssueModel>[]
            : issues.where((i) => i.authorId == uid).toList(growable: false));
    var active = 0;
    var resolved = 0;
    var upvotes = 0;
    var downvotes = 0;
    for (final item in scoped) {
      final isRes = item.statusCode == 'RESOLVED' ||
          item.status.toLowerCase().startsWith('resolv');
      if (isRes) {
        resolved++;
      } else {
        active++;
      }
      upvotes += item.upvotes;
      downvotes += item.downvotes;
    }
    return UserIssueStatsModel(
      publishedCount: scoped.length,
      activeCount: active,
      resolvedCount: resolved,
      deletedCount: effectiveDeleted,
      maxActive: defaultMaxActiveIssues,
      upvotesCount: upvotes,
      downvotesCount: downvotes,
    );
  }
}

class UserModel {
  static const int maxActiveIssues = UserIssueStatsModel.defaultMaxActiveIssues;

  final String id;
  final String name;
  final String email;
  final String matricula;
  final String campus;
  final String? campusId;
  final String? sector;
  final String? sectorId;
  final String role;
  final String? avatarUrl;
  final bool emailVerified;
  final UserIssueStatsModel? issueStats;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.matricula,
    required this.campus,
    this.campusId,
    this.sector,
    this.sectorId,
    this.role = 'STUDENT',
    this.avatarUrl,
    this.emailVerified = true,
    this.issueStats,
  });

  bool get isAdmin => role.trim().toUpperCase() == 'ADMIN';

  bool get isSectorManager {
    final normalized = role.trim().toUpperCase();
    return normalized == 'STAFF' || normalized == 'ADMIN';
  }

  /// Indica se o usuário possui papel de moderador (`STAFF` ou `ADMIN`).
  bool get canModerate => isSectorManager;

  /// Nome limpo do setor exibido no cabeçalho do responsável (ex.: "Informática").
  String get sectorDisplayName {
    final raw = (sector != null && sector!.trim().isNotEmpty)
        ? sector!.trim()
        : name.trim();
    final cleaned = raw.replaceFirst(
      RegExp(r'^setor\s+(de\s+)?', caseSensitive: false),
      '',
    );
    return cleaned.isNotEmpty ? cleaned : 'Setor IFPI';
  }

  /// Verifica se este responsável de setor gerencia o setor da [issue].
  bool managesIssueSector(IssueModel issue) {
    final normalizedRole = role.trim().toUpperCase();
    if (normalizedRole == 'ADMIN') return true;
    if (normalizedRole != 'STAFF') return false;
    final hasAssignedSector =
        (sectorId?.trim().isNotEmpty ?? false) || (sector?.trim().isNotEmpty ?? false);
    if (!hasAssignedSector) return true;
    if (sectorId != null &&
        issue.sectorId != null &&
        sectorId!.trim() == issue.sectorId!.trim()) {
      return true;
    }
    final ownKey = _foldText(sectorDisplayName);
    if (ownKey.isEmpty) return false;
    final targetText = _foldText('${issue.sectorName ?? ''} ${issue.location}');
    return targetText.contains(ownKey);
  }

  static String _foldText(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[áàâã]'), 'a')
        .replaceAll(RegExp(r'[éèê]'), 'e')
        .replaceAll(RegExp(r'[íìî]'), 'i')
        .replaceAll(RegExp(r'[óòôõ]'), 'o')
        .replaceAll(RegExp(r'[úùû]'), 'u')
        .replaceAll('ç', 'c');
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? matricula,
    String? campus,
    String? campusId,
    String? sector,
    String? sectorId,
    String? role,
    String? avatarUrl,
    bool clearAvatar = false,
    bool? emailVerified,
    UserIssueStatsModel? issueStats,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      matricula: matricula ?? this.matricula,
      campus: campus ?? this.campus,
      campusId: campusId ?? this.campusId,
      sector: sector ?? this.sector,
      sectorId: sectorId ?? this.sectorId,
      role: role ?? this.role,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      emailVerified: emailVerified ?? this.emailVerified,
      issueStats: issueStats ?? this.issueStats,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final hasServerStats = json.containsKey('publishedIssuesCount') ||
        json.containsKey('activeIssuesCount') ||
        json.containsKey('availableIssueSlots');
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'email': final String email,
        'matricula': final String matricula,
        'campus': final String campus,
      } =>
        UserModel(
          id: id,
          name: name,
          email: email,
          matricula: matricula,
          campus: campus,
          campusId: json['campusId'] as String?,
          sector: json['sector'] as String?,
          sectorId: json['sectorId'] as String?,
          role: json['role'] is String ? json['role'] as String : 'STUDENT',
          avatarUrl: json['avatarUrl'] as String?,
          emailVerified: json['emailVerified'] is bool
              ? json['emailVerified'] as bool
              : true,
          issueStats:
              hasServerStats ? UserIssueStatsModel.fromUserJson(json) : null,
        ),
      _ => throw const FormatException('Invalid User JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'matricula': matricula,
      'campus': campus,
      if (campusId != null) 'campusId': campusId,
      if (sector != null) 'sector': sector,
      if (sectorId != null) 'sectorId': sectorId,
      'role': role,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'emailVerified': emailVerified,
    };
  }
}
