/// Representa um campus ativo retornado por `/api/v1/campuses`.
class CampusModel {
  /// Catálogo padrão de campi do IFPI (atualmente restrito ao Campus Paulistana).
  static const List<CampusModel> defaultIfpiCampuses = [
    CampusModel(id: 'c1', name: 'Campus Paulistana', code: 'CAPAU'),
  ];

  final String id;
  final String name;
  final String code;

  const CampusModel({
    required this.id,
    required this.name,
    required this.code,
  });

  CampusModel copyWith({
    String? id,
    String? name,
    String? code,
  }) {
    return CampusModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
    );
  }

  factory CampusModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'code': final String code,
      } =>
        CampusModel(id: id, name: name, code: code),
      _ => throw const FormatException('Invalid Campus JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
    };
  }
}
