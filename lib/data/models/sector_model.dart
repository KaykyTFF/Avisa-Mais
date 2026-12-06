/// Representa um setor ativo retornado por `/api/v1/campuses/{campusId}/sectors`.
class SectorModel {
  final String id;
  final String campusId;
  final String name;

  const SectorModel({
    required this.id,
    required this.campusId,
    required this.name,
  });

  SectorModel copyWith({
    String? id,
    String? campusId,
    String? name,
  }) {
    return SectorModel(
      id: id ?? this.id,
      campusId: campusId ?? this.campusId,
      name: name ?? this.name,
    );
  }

  factory SectorModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'campusId': final String campusId,
        'name': final String name,
      } =>
        SectorModel(id: id, campusId: campusId, name: name),
      _ => throw const FormatException('Invalid Sector JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'campusId': campusId,
      'name': name,
    };
  }
}
