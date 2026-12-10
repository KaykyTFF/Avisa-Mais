class CommentModel {
  final String id;
  final String? issueId;
  final String? authorId;
  final String userName;
  final String userRole;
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
    this.authorRole,
    required this.content,
    required this.createdAt,
    this.isOfficial = false,
  });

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
      if (authorRole != null) 'authorRole': authorRole,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'isOfficial': isOfficial,
    };
  }
}
