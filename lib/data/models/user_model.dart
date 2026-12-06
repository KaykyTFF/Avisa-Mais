class UserModel {
  final String id;
  final String name;
  final String email;
  final String matricula;
  final String campus;
  final String? campusId;
  final String role;
  final String? avatarUrl;
  final bool emailVerified;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.matricula,
    required this.campus,
    this.campusId,
    this.role = 'STUDENT',
    this.avatarUrl,
    this.emailVerified = true,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? matricula,
    String? campus,
    String? campusId,
    String? role,
    String? avatarUrl,
    bool clearAvatar = false,
    bool? emailVerified,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      matricula: matricula ?? this.matricula,
      campus: campus ?? this.campus,
      campusId: campusId ?? this.campusId,
      role: role ?? this.role,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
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
          role: json['role'] is String ? json['role'] as String : 'STUDENT',
          avatarUrl: json['avatarUrl'] as String?,
          emailVerified: json['emailVerified'] is bool
              ? json['emailVerified'] as bool
              : true,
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
      'role': role,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'emailVerified': emailVerified,
    };
  }
}
