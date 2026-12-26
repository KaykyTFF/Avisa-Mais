class IssueModel {
  static const int maxPhotos = 5;

  final String id;
  final String title;
  final String location;
  final String status;
  final int upvotes;
  final int downvotes;
  final bool userUpvoted;
  final bool userDownvoted;
  final String? description;
  final String? imageUrl;
  final List<String> imageUrls;
  final DateTime? createdAt;
  final String? campusId;
  final String? campusName;
  final String? sectorId;
  final String? sectorName;
  final String? authorId;
  final String? authorName;
  final String? statusCode;

  const IssueModel({
    required this.id,
    required this.title,
    required this.location,
    required this.status,
    required this.upvotes,
    required this.downvotes,
    this.userUpvoted = false,
    this.userDownvoted = false,
    this.description,
    this.imageUrl,
    this.imageUrls = const [],
    this.createdAt,
    this.campusId,
    this.campusName,
    this.sectorId,
    this.sectorName,
    this.authorId,
    this.authorName,
    this.statusCode,
  });

  int get score => upvotes - downvotes;

  /// Lista efetiva de fotos da ocorrência (até [maxPhotos]), combinando
  /// `imageUrls` e `imageUrl` sem duplicatas.
  List<String> get galleryImages {
    final result = <String>[
      for (final raw in imageUrls)
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    final cover = imageUrl?.trim();
    if (cover != null && cover.isNotEmpty && !result.contains(cover)) {
      result.insert(0, cover);
    }
    return List.unmodifiable(result.take(maxPhotos));
  }

  IssueModel copyWith({
    String? id,
    String? title,
    String? location,
    String? status,
    int? upvotes,
    int? downvotes,
    bool? userUpvoted,
    bool? userDownvoted,
    String? description,
    String? imageUrl,
    List<String>? imageUrls,
    DateTime? createdAt,
    String? campusId,
    String? campusName,
    String? sectorId,
    String? sectorName,
    String? authorId,
    String? authorName,
    String? statusCode,
  }) {
    return IssueModel(
      id: id ?? this.id,
      title: title ?? this.title,
      location: location ?? this.location,
      status: status ?? this.status,
      upvotes: upvotes ?? this.upvotes,
      downvotes: downvotes ?? this.downvotes,
      userUpvoted: userUpvoted ?? this.userUpvoted,
      userDownvoted: userDownvoted ?? this.userDownvoted,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt ?? this.createdAt,
      campusId: campusId ?? this.campusId,
      campusName: campusName ?? this.campusName,
      sectorId: sectorId ?? this.sectorId,
      sectorName: sectorName ?? this.sectorName,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      statusCode: statusCode ?? this.statusCode,
    );
  }

  static String normalizeStatusLabel(String rawStatus, {String? statusLabel}) {
    if (statusLabel != null && statusLabel.trim().isNotEmpty) {
      return statusLabel.trim();
    }
    return switch (rawStatus.trim().toUpperCase()) {
      'PENDING' => 'Pendente',
      'IN_PROGRESS' => 'Em andamento',
      'RESOLVED' => 'Resolvido',
      _ => rawStatus,
    };
  }

  factory IssueModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'title': final String title,
        'location': final String location,
        'status': final String rawStatus,
        'upvotes': final int upvotes,
        'downvotes': final int downvotes,
      } =>
        IssueModel(
          id: id,
          title: title,
          location: location,
          status: normalizeStatusLabel(
            rawStatus,
            statusLabel: json['statusLabel'] as String?,
          ),
          statusCode: json['statusCode'] as String? ??
              (_isCanonicalStatus(rawStatus) ? rawStatus : null),
          upvotes: upvotes,
          downvotes: downvotes,
          userUpvoted: json['userUpvoted'] as bool? ?? false,
          userDownvoted: json['userDownvoted'] as bool? ?? false,
          description: _normalizeOptionalText(json['description']),
          imageUrl: _normalizeOptionalText(json['imageUrl']) ??
              _parseImageUrls(json['imageUrls']).firstOrNull,
          imageUrls: _parseImageUrls(json['imageUrls']),
          createdAt: json['createdAt'] is String
              ? DateTime.tryParse(json['createdAt'] as String)
              : null,
          campusId: json['campusId'] as String?,
          campusName: json['campusName'] as String?,
          sectorId: json['sectorId'] as String?,
          sectorName: json['sectorName'] as String?,
          authorId: json['authorId'] as String?,
          authorName: json['authorName'] as String?,
        ),
      _ => throw const FormatException('Invalid Issue JSON format.'),
    };
  }

  static List<String> _parseImageUrls(Object? raw) {
    if (raw is! List<dynamic>) return const [];
    final urls = <String>[];
    for (final item in raw) {
      if (item is! String) continue;
      final clean = item.trim();
      if (clean.isNotEmpty && !urls.contains(clean)) {
        urls.add(clean);
      }
      if (urls.length >= maxPhotos) break;
    }
    return List.unmodifiable(urls);
  }

  static bool _isCanonicalStatus(String status) {
    return status == 'PENDING' ||
        status == 'IN_PROGRESS' ||
        status == 'RESOLVED';
  }

  static String? _normalizeOptionalText(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'location': location,
      'status': status,
      'upvotes': upvotes,
      'downvotes': downvotes,
      'userUpvoted': userUpvoted,
      'userDownvoted': userDownvoted,
      if (description != null) 'description': description,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (imageUrls.isNotEmpty) 'imageUrls': imageUrls,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (campusId != null) 'campusId': campusId,
      if (campusName != null) 'campusName': campusName,
      if (sectorId != null) 'sectorId': sectorId,
      if (sectorName != null) 'sectorName': sectorName,
      if (authorId != null) 'authorId': authorId,
      if (authorName != null) 'authorName': authorName,
      if (statusCode != null) 'statusCode': statusCode,
    };
  }
}
