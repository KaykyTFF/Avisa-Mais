/// Representa um campus ativo retornado por `/api/v1/campuses`.
class CampusModel {
  /// Catálogo completo dos 23 campi oficiais do IFPI (usado em modo offline e fallback).
  static const List<CampusModel> defaultIfpiCampuses = [
    CampusModel(id: 'c1', name: 'Campus Teresina Central', code: 'CATCE'),
    CampusModel(id: 'c2', name: 'Campus Teresina Dirceu Arcoverde', code: 'CATDA'),
    CampusModel(id: 'c3', name: 'Campus Teresina Zona Sul', code: 'CATZS'),
    CampusModel(id: 'c4', name: 'Campus Altos', code: 'CAALT'),
    CampusModel(id: 'c5', name: 'Campus Angical', code: 'CAANG'),
    CampusModel(id: 'c6', name: 'Campus Barras', code: 'CABAR'),
    CampusModel(id: 'c7', name: 'Campus Campo Maior', code: 'CACAM'),
    CampusModel(id: 'c8', name: 'Campus Cocal', code: 'CACOC'),
    CampusModel(id: 'c9', name: 'Campus Corrente', code: 'CACOR'),
    CampusModel(id: 'c10', name: 'Campus Esperantina', code: 'CAESP'),
    CampusModel(id: 'c11', name: 'Campus Floriano', code: 'CAFLO'),
    CampusModel(id: 'c12', name: 'Campus José de Freitas', code: 'CAJFR'),
    CampusModel(id: 'c13', name: 'Campus Oeiras', code: 'CAOEI'),
    CampusModel(id: 'c14', name: 'Campus Parnaíba', code: 'CAPAR'),
    CampusModel(id: 'c15', name: 'Campus Paulistana', code: 'CAPAU'),
    CampusModel(id: 'c16', name: 'Campus Pedro II', code: 'CAPED'),
    CampusModel(id: 'c17', name: 'Campus Picos', code: 'CAPIC'),
    CampusModel(id: 'c18', name: 'Campus Pio IX', code: 'CAPIO'),
    CampusModel(id: 'c19', name: 'Campus Piripiri', code: 'CAPIR'),
    CampusModel(id: 'c20', name: 'Campus São João do Piauí', code: 'CASJP'),
    CampusModel(id: 'c21', name: 'Campus São Raimundo Nonato', code: 'CASRN'),
    CampusModel(id: 'c22', name: 'Campus Uruçuí', code: 'CAURU'),
    CampusModel(id: 'c23', name: 'Campus Valença do Piauí', code: 'CAVAL'),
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
