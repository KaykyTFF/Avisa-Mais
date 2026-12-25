import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_env.dart';
import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';

/// Executa upload HTTP multipart (`POST`) com timeout e tradução segura de erros.
Future<http.Response> executeMultipartUpload({
  required http.Client client,
  required String path,
  required String fieldName,
  required List<int> bytes,
  required String filename,
  required Duration timeout,
  String? baseUrlOverride,
  String? accessToken,
}) async {
  final uri = AppEnv.buildUri(path, baseUrlOverride: baseUrlOverride);
  final req = http.MultipartRequest('POST', uri)
    ..headers['Accept'] = 'application/json'
    ..files.add(
      http.MultipartFile.fromBytes(fieldName, bytes, filename: filename),
    );
  if (accessToken != null && accessToken.isNotEmpty) {
    req.headers['Authorization'] = 'Bearer $accessToken';
  }
  try {
    final streamed = await client.send(req).timeout(timeout);
    return await http.Response.fromStream(streamed).timeout(timeout);
  } on TimeoutException {
    throw AppException.timeout();
  } on AppException {
    rethrow;
  } catch (error) {
    AppLogger.warning(
      'Multipart failure on POST $path',
      tag: 'ApiClientService',
      error: error,
    );
    throw AppException.network();
  }
}

/// Interpreta respostas HTTP da `avisa-mais-api`, convertendo payloads de erro
/// no contrato padronizado [AppException].
Map<String, dynamic> parseApiResponse(http.Response response) {
  final rawText = utf8.decode(response.bodyBytes).trim();
  if (response.statusCode >= 200 && response.statusCode < 300) {
    if (response.statusCode == 204 || rawText.isEmpty) {
      return const <String, dynamic>{};
    }
    final decoded = jsonDecode(rawText);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('Expected JSON object from server.');
  }

  if (rawText.isNotEmpty) {
    try {
      final decoded = jsonDecode(rawText);
      if (decoded is Map<String, dynamic>) {
        throw AppException.fromApiJson(
          decoded,
          fallbackStatusCode: response.statusCode,
        );
      }
    } on AppException {
      rethrow;
    } catch (_) {}
  }

  throw AppException.fromApiJson(
    const <String, dynamic>{},
    fallbackStatusCode: response.statusCode,
  );
}
