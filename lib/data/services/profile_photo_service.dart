import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';

/// Origem suportada para captura/seleção de foto de perfil.
enum PhotoPickSource { gallery, camera }

/// Serviço isolado para seleção, validação (formato/tamanho) e persistência
/// local de avatar do usuário até a implantação de Object Storage na API.
abstract interface class ProfilePhotoService {
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  Future<String?> pickPhotoDataUri(PhotoPickSource source);
  Future<void> saveLocalAvatar(String userId, String dataUri);
  Future<String?> readLocalAvatar(String userId);
  Future<void> clearLocalAvatar(String userId);
}

/// Valida assinatura real (*magic bytes*) e tamanho máximo (`<= 5 MB`) da imagem.
String validateAndEncodeImageBytes(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw AppException.validation(
      details: const ['Não foi possível ler o arquivo de imagem selecionado.'],
    );
  }
  if (bytes.lengthInBytes > ProfilePhotoService.maxPhotoBytes) {
    throw AppException.validation(
      details: const ['A imagem selecionada deve ter no máximo 5 MB.'],
    );
  }

  final mime = _detectSupportedMime(bytes);
  if (mime == null) {
    throw AppException.validation(
      details: const ['Formato inválido. Escolha uma imagem PNG, JPG ou WEBP.'],
    );
  }

  return 'data:$mime;base64,${base64Encode(bytes)}';
}

String? _detectSupportedMime(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// Implementação multiplataforma baseada em `image_picker` (Web, Mobile e Desktop).
class DeviceProfilePhotoService implements ProfilePhotoService {
  final ImagePicker _picker;
  final FlutterSecureStorage _storage;

  DeviceProfilePhotoService({
    ImagePicker? picker,
    FlutterSecureStorage? storage,
  })  : _picker = picker ?? ImagePicker(),
        _storage = storage ?? const FlutterSecureStorage();

  String _avatarKey(String userId) => 'avisa_mais_avatar_v1_$userId';

  @override
  Future<String?> pickPhotoDataUri(PhotoPickSource source) async {
    try {
      final imageSource = source == PhotoPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final picked = await _picker.pickImage(
        source: imageSource,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 82,
      );
      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      return validateAndEncodeImageBytes(bytes);
    } on AppException {
      rethrow;
    } catch (error) {
      AppLogger.warning(
        'Failed to pick profile image from $source',
        tag: 'ProfilePhotoService',
        error: error,
      );
      throw AppException.validation(
        details: const [
          'Não foi possível acessar a câmera ou galeria neste dispositivo.',
        ],
      );
    }
  }

  @override
  Future<void> saveLocalAvatar(String userId, String dataUri) async {
    if (userId.trim().isEmpty) return;
    try {
      await _storage.write(key: _avatarKey(userId), value: dataUri);
    } catch (error) {
      AppLogger.warning(
        'Could not persist local avatar cache',
        tag: 'ProfilePhotoService',
        error: error,
      );
    }
  }

  @override
  Future<String?> readLocalAvatar(String userId) async {
    if (userId.trim().isEmpty) return null;
    try {
      final stored = await _storage.read(key: _avatarKey(userId));
      return (stored != null && stored.isNotEmpty) ? stored : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearLocalAvatar(String userId) async {
    if (userId.trim().isEmpty) return;
    try {
      await _storage.delete(key: _avatarKey(userId));
    } catch (_) {}
  }
}

/// Implementação em memória para testes unitários e de widgets.
class InMemoryProfilePhotoService implements ProfilePhotoService {
  final Map<String, String> _avatars = <String, String>{};
  String? nextPickedDataUri;

  InMemoryProfilePhotoService({this.nextPickedDataUri});

  @override
  Future<String?> pickPhotoDataUri(PhotoPickSource source) async =>
      nextPickedDataUri;

  @override
  Future<void> saveLocalAvatar(String userId, String dataUri) async {
    _avatars[userId] = dataUri;
  }

  @override
  Future<String?> readLocalAvatar(String userId) async => _avatars[userId];

  @override
  Future<void> clearLocalAvatar(String userId) async {
    _avatars.remove(userId);
  }
}
