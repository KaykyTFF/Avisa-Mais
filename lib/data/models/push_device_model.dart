/// Representa um dispositivo push (FCM) registrado para o usuário autenticado.
class PushDeviceModel {
  final String id;
  final String platform;
  final String deviceName;
  final String tokenPreview;
  final bool isActive;
  final DateTime lastSeenAt;
  final DateTime createdAt;

  const PushDeviceModel({
    required this.id,
    required this.platform,
    required this.deviceName,
    required this.tokenPreview,
    required this.isActive,
    required this.lastSeenAt,
    required this.createdAt,
  });

  factory PushDeviceModel.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'platform': final String platform,
        'lastSeenAt': final String lastSeenRaw,
        'createdAt': final String createdAtRaw,
      } =>
        PushDeviceModel(
          id: id,
          platform: platform,
          deviceName: json['deviceName'] as String? ?? '',
          tokenPreview: json['tokenPreview'] as String? ?? '***',
          isActive: json['isActive'] as bool? ?? true,
          lastSeenAt: DateTime.tryParse(lastSeenRaw) ?? DateTime.now().toUtc(),
          createdAt: DateTime.tryParse(createdAtRaw) ?? DateTime.now().toUtc(),
        ),
      _ => throw const FormatException('Invalid PushDevice JSON format.'),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'platform': platform,
      'deviceName': deviceName,
      'tokenPreview': tokenPreview,
      'isActive': isActive,
      'lastSeenAt': lastSeenAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
