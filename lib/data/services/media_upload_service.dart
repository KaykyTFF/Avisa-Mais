import 'dart:convert';
import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import 'api_client_service.dart';

/// Envia imagens (`data:` URI ou URL remota) para os endpoints `/api/v1/uploads/*`
/// (MinIO/S3) e devolve a URL pública persistível.
abstract final class MediaUploadService {
  static final RegExp _dataUriPattern = RegExp(
    r'^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$',
    dotAll: true,
  );

  static Future<String> uploadImageDataUri({
    required ApiClientService apiClient,
    required String endpoint,
    required String dataUriOrUrl,
  }) async {
    final trimmed = dataUriOrUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final decoded = _decodeDataUri(trimmed);
    final res = await apiClient.postMultipart(
      endpoint,
      fieldName: 'file',
      bytes: decoded.bytes,
      filename: decoded.filename,
      authenticated: true,
    );
    final uploadedUrl = res['url'];
    if (uploadedUrl is! String || uploadedUrl.trim().isEmpty) {
      throw const FormatException('Missing url in upload response.');
    }
    return uploadedUrl.trim();
  }

  static Future<List<String>> uploadImageBatch({
    required ApiClientService apiClient,
    required String endpoint,
    required List<String> candidates,
    int maxCount = 5,
  }) async {
    final uploaded = <String>[];
    for (final raw in candidates.take(maxCount)) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      uploaded.add(
        await uploadImageDataUri(
          apiClient: apiClient,
          endpoint: endpoint,
          dataUriOrUrl: trimmed,
        ),
      );
    }
    return List.unmodifiable(uploaded);
  }

  static ({Uint8List bytes, String filename}) _decodeDataUri(String dataUri) {
    final match = _dataUriPattern.firstMatch(dataUri);
    if (match == null) {
      throw AppException.validation(
        details: const ['Formato de imagem inválido. Escolha PNG, JPG ou WEBP.'],
      );
    }

    final mime = match.group(1)!.toLowerCase();
    final ext = switch (mime) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/jpeg' || 'image/jpg' => '.jpg',
      _ => throw AppException.validation(
          details: const ['Formato inválido. Escolha uma imagem PNG, JPG ou WEBP.'],
        ),
    };

    try {
      final bytes = base64Decode(match.group(2)!.replaceAll(RegExp(r'\s+'), ''));
      if (bytes.isEmpty) {
        throw AppException.validation(
          details: const ['Não foi possível ler o arquivo de imagem selecionado.'],
        );
      }
      return (bytes: bytes, filename: 'upload$ext');
    } on AppException {
      rethrow;
    } catch (_) {
      throw AppException.validation(
        details: const ['Arquivo de imagem inválido ou corrompido.'],
      );
    }
  }
}
