import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';

/// Origem da captura de foto no dispositivo.
enum PhotoPickSource { camera, gallery }

/// Contrato para seleção e cache local de fotos de perfil.
abstract interface class ProfilePhotoService {
  Future<String?> pickPhotoDataUri(PhotoPickSource source);
  Future<void> saveLocalAvatar(String userId, String dataUri);
  Future<String?> readLocalAvatar(String userId);
  Future<void> clearLocalAvatar(String userId);
}

/// Implementação real com [ImagePicker] sem dependência de `dart:io`.
class DeviceProfilePhotoService implements ProfilePhotoService {
  final ImagePicker _picker;
  final Map<String, String> _localAvatars = <String, String>{};

  DeviceProfilePhotoService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  @override
  Future<String?> pickPhotoDataUri(PhotoPickSource source) async {
    try {
      final imageSource = source == PhotoPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final file = await _picker.pickImage(
        source: imageSource,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 78,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;

      final mimeType = _resolveMimeType(file.name);
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    } catch (error) {
      AppLogger.warning(
        'Profile photo pick failed',
        tag: 'ProfilePhotoService',
        error: error,
      );
      throw const AppException(
        statusCode: 0,
        code: 'MEDIA_PICK_ERROR',
        message: 'Unable to select profile image.',
      );
    }
  }

  @override
  Future<void> saveLocalAvatar(String userId, String dataUri) async {
    _localAvatars[userId] = dataUri;
  }

  @override
  Future<String?> readLocalAvatar(String userId) async {
    return _localAvatars[userId];
  }

  @override
  Future<void> clearLocalAvatar(String userId) async {
    _localAvatars.remove(userId);
  }

  String _resolveMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

/// Implementação em memória de [ProfilePhotoService] para testes unitários.
class InMemoryProfilePhotoService implements ProfilePhotoService {
  final Map<String, String> _localAvatars = <String, String>{};
  String? nextPickedDataUri;

  InMemoryProfilePhotoService({this.nextPickedDataUri});

  @override
  Future<String?> pickPhotoDataUri(PhotoPickSource source) async {
    return nextPickedDataUri;
  }

  @override
  Future<void> saveLocalAvatar(String userId, String dataUri) async {
    _localAvatars[userId] = dataUri;
  }

  @override
  Future<String?> readLocalAvatar(String userId) async {
    return _localAvatars[userId];
  }

  @override
  Future<void> clearLocalAvatar(String userId) async {
    _localAvatars.remove(userId);
  }
}
