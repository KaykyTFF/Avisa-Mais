class CommentModel {
  static const String _replyPrefix = 'Respondendo a ';

  final String id;
  final String? issueId;
  final String? authorId;
  final String userName;
  final String userRole;
  final String? userAvatarUrl;
  final String? authorRole;
  final String content;
  final DateTime createdAt;
  final bool isOfficial;

  const CommentModel({
    required this.id,
    this.issueId,
    this.authorId,
    required this.userName,
    this.userRole = 'Aluno',
    this.userAvatarUrl,
    this.authorRole,
    required this.content,
    required this.createdAt,
    this.isOfficial = false,
  });

  /// Formata um comentário como resposta no estilo Twitter (`Respondendo a ...`).
  static String formatReplyContent({
    required String replyToName,
    required String body,
  }) {
    final target = replyToName.trim();
    final cleanBody = body.trim();
    if (target.isEmpty) return cleanBody;
    return '$_replyPrefix$target\n$cleanBody';
  }

  /// Nome da pessoa respondida neste comentário, quando for uma resposta.
  String? get replyToName {
    if (!content.startsWith(_replyPrefix)) return null;
    final breakIndex = content.indexOf('\n');
    if (breakIndex <= _replyPrefix.length) return null;
    final target = content.substring(_replyPrefix.length, breakIndex).trim();
    return target.isEmpty ? null : target;
  }

  /// Texto exibível do comentário sem o cabeçalho interno `Respondendo a ...`.
  String get displayContent {
    if (replyToName == null) return content;
    final breakIndex = content.indexOf('\n');
    return content.substring(breakIndex + 1).trimLeft();
  }

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'userName': final String userName,
        'content': final String content,
      } =>
        CommentModel(
          id: id,
          issueId: json['issueId'] as String?,
          authorId: json['authorId'] as String?,
          userName: userName,
          userRole: json['userRole'] as String? ?? 'Aluno',
          userAvatarUrl: (json['userAvatarUrl'] ?? json['avatarUrl']) as String?,
          authorRole: json['authorRole'] as String?,
          content: content,
          createdAt: json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
              : DateTime.now(),
          isOfficial: json['isOfficial'] as bool? ?? false,
        ),
      _ => throw const FormatException('Invalid Comment JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (issueId != null) 'issueId': issueId,
      if (authorId != null) 'authorId': authorId,
      'userName': userName,
      'userRole': userRole,
      if (userAvatarUrl != null) 'userAvatarUrl': userAvatarUrl,
      if (authorRole != null) 'authorRole': authorRole,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'isOfficial': isOfficial,
    };
  }
}
