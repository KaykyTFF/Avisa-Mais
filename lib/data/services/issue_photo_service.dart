import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import 'profile_photo_service.dart';

/// Contrato para seleção de imagens da câmera/galeria e cache local de fotos de ocorrências.
abstract interface class IssuePhotoService {
  Future<String?> pickIssuePhotoDataUri(PhotoPickSource source);
  void saveLocalPhoto(String issueId, String dataUri);
  String? readLocalPhoto(String issueId);
  void removeLocalPhoto(String issueId);
}

/// Implementação de [IssuePhotoService] usando [ImagePicker] (compatível com mobile/web/desktop).
class DeviceIssuePhotoService implements IssuePhotoService {
  final ImagePicker _picker;
  final Map<String, String> _photosByIssueId = <String, String>{};

  DeviceIssuePhotoService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  @override
  Future<String?> pickIssuePhotoDataUri(PhotoPickSource source) async {
    try {
      final imageSource = source == PhotoPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final file = await _picker.pickImage(
        source: imageSource,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;

      final mimeType = _resolveMimeType(file.name);
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    } catch (error) {
      AppLogger.warning(
        'Issue photo pick failed',
        tag: 'IssuePhotoService',
        error: error,
      );
      throw const AppException(
        statusCode: 0,
        code: 'MEDIA_PICK_ERROR',
        message: 'Unable to select issue photo.',
      );
    }
  }

  @override
  void saveLocalPhoto(String issueId, String dataUri) {
    if (issueId.trim().isEmpty || dataUri.trim().isEmpty) return;
    _photosByIssueId[issueId] = dataUri;
  }

  @override
  String? readLocalPhoto(String issueId) => _photosByIssueId[issueId];

  @override
  void removeLocalPhoto(String issueId) {
    _photosByIssueId.remove(issueId);
  }

  String _resolveMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

/// Implementação em memória de [IssuePhotoService] para testes e modo offline.
class InMemoryIssuePhotoService implements IssuePhotoService {
  final Map<String, String> _photosByIssueId = <String, String>{};
  String? nextPickedDataUri;

  InMemoryIssuePhotoService({this.nextPickedDataUri});

  @override
  Future<String?> pickIssuePhotoDataUri(PhotoPickSource source) async {
    return nextPickedDataUri;
  }

  @override
  void saveLocalPhoto(String issueId, String dataUri) {
    _photosByIssueId[issueId] = dataUri;
  }

  @override
  String? readLocalPhoto(String issueId) => _photosByIssueId[issueId];

  @override
  void removeLocalPhoto(String issueId) {
    _photosByIssueId.remove(issueId);
  }
}
