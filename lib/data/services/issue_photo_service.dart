import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../models/issue_model.dart';
import 'profile_photo_service.dart';

/// Contrato para seleção de imagens da câmera/galeria e cache local de fotos de ocorrências.
abstract interface class IssuePhotoService {
  Future<String?> pickIssuePhotoDataUri(PhotoPickSource source);
  Future<List<String>> pickMultipleIssuePhotosDataUris({
    int maxCount = IssueModel.maxPhotos,
  });
  void saveLocalPhoto(String issueId, String dataUri);
  void saveLocalPhotos(String issueId, List<String> dataUris);
  String? readLocalPhoto(String issueId);
  List<String> readLocalPhotos(String issueId);
  void removeLocalPhoto(String issueId);
}

/// Implementação de [IssuePhotoService] usando [ImagePicker] (compatível com mobile/web/desktop).
class DeviceIssuePhotoService implements IssuePhotoService {
  final ImagePicker _picker;
  final Map<String, List<String>> _photosByIssueId = <String, List<String>>{};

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
      return await _encodePickedFile(file);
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
  Future<List<String>> pickMultipleIssuePhotosDataUris({
    int maxCount = IssueModel.maxPhotos,
  }) async {
    if (maxCount <= 0) return const [];
    if (maxCount == 1) {
      final single = await pickIssuePhotoDataUri(PhotoPickSource.gallery);
      return single != null ? [single] : const [];
    }
    try {
      final files = await _picker.pickMultiImage(
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
        limit: maxCount,
      );
      final encoded = <String>[];
      for (final file in files.take(maxCount)) {
        final uri = await _encodePickedFile(file);
        if (uri != null) encoded.add(uri);
      }
      return List.unmodifiable(encoded);
    } catch (error) {
      AppLogger.warning(
        'Multiple issue photos pick failed',
        tag: 'IssuePhotoService',
        error: error,
      );
      throw const AppException(
        statusCode: 0,
        code: 'MEDIA_PICK_ERROR',
        message: 'Unable to select issue photos.',
      );
    }
  }

  Future<String?> _encodePickedFile(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    final mimeType = _resolveMimeType(file.name);
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  @override
  void saveLocalPhoto(String issueId, String dataUri) {
    if (issueId.trim().isEmpty || dataUri.trim().isEmpty) return;
    _photosByIssueId[issueId] = [dataUri.trim()];
  }

  @override
  void saveLocalPhotos(String issueId, List<String> dataUris) {
    final cleaned = dataUris
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(IssueModel.maxPhotos)
        .toList(growable: false);
    if (issueId.trim().isEmpty || cleaned.isEmpty) return;
    _photosByIssueId[issueId] = cleaned;
  }

  @override
  String? readLocalPhoto(String issueId) =>
      _photosByIssueId[issueId]?.firstOrNull;

  @override
  List<String> readLocalPhotos(String issueId) =>
      List.unmodifiable(_photosByIssueId[issueId] ?? const <String>[]);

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
  final Map<String, List<String>> _photosByIssueId = <String, List<String>>{};
  String? nextPickedDataUri;
  List<String>? nextPickedDataUris;

  InMemoryIssuePhotoService({
    this.nextPickedDataUri,
    this.nextPickedDataUris,
  });

  @override
  Future<String?> pickIssuePhotoDataUri(PhotoPickSource source) async {
    return nextPickedDataUri;
  }

  @override
  Future<List<String>> pickMultipleIssuePhotosDataUris({
    int maxCount = IssueModel.maxPhotos,
  }) async {
    if (maxCount <= 0) return const [];
    if (nextPickedDataUris != null) {
      return List.unmodifiable(nextPickedDataUris!.take(maxCount));
    }
    return nextPickedDataUri != null ? [nextPickedDataUri!] : const [];
  }

  @override
  void saveLocalPhoto(String issueId, String dataUri) {
    if (issueId.trim().isEmpty || dataUri.trim().isEmpty) return;
    _photosByIssueId[issueId] = [dataUri.trim()];
  }

  @override
  void saveLocalPhotos(String issueId, List<String> dataUris) {
    final cleaned = dataUris
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(IssueModel.maxPhotos)
        .toList(growable: false);
    if (issueId.trim().isEmpty || cleaned.isEmpty) return;
    _photosByIssueId[issueId] = cleaned;
  }

  @override
  String? readLocalPhoto(String issueId) =>
      _photosByIssueId[issueId]?.firstOrNull;

  @override
  List<String> readLocalPhotos(String issueId) =>
      List.unmodifiable(_photosByIssueId[issueId] ?? const <String>[]);

  @override
  void removeLocalPhoto(String issueId) {
    _photosByIssueId.remove(issueId);
  }
}
