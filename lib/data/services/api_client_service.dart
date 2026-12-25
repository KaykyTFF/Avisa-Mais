import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_env.dart';
import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../core/network/api_endpoints.dart';
import '../models/auth_tokens_model.dart';
import 'api_response_parser.dart';
import 'secure_storage_service.dart';

/// Contrato do cliente HTTP centralizado para comunicação com a `avisa-mais-api`.
abstract interface class ApiClientService {
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  });
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  });
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  });
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  });
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool authenticated = true,
  });
  Future<void> deleteVoid(String path, {bool authenticated = true});
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    bool authenticated = true,
  });
  void dispose();
}

/// Implementação de [ApiClientService] com suporte a Bearer JWT, rotação
/// transparente de refresh token em `401` e tradução para [AppException].
class HttpApiClientService implements ApiClientService {
  final SecureStorageService _storage;
  final http.Client _client;
  final String? _baseUrl;
  final Duration _timeout;
  Future<AuthTokensModel>? _refreshInFlight;

  HttpApiClientService({
    required SecureStorageService secureStorage,
    http.Client? httpClient,
    String? baseUrlOverride,
    Duration? timeoutOverride,
  })  : _storage = secureStorage,
        _client = httpClient ?? http.Client(),
        _baseUrl = baseUrlOverride,
        _timeout = timeoutOverride ?? AppEnv.requestTimeout;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) =>
      _sendJson(
        method: 'GET',
        path: path,
        queryParameters: queryParameters,
        authenticated: authenticated,
      );

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) =>
      _sendJson(method: 'POST', path: path, body: body, authenticated: authenticated);

  @override
  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) =>
      _sendJson(method: 'PUT', path: path, body: body, authenticated: authenticated);

  @override
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) =>
      _sendJson(method: 'PATCH', path: path, body: body, authenticated: authenticated);

  @override
  Future<Map<String, dynamic>> deleteJson(String path, {bool authenticated = true}) =>
      _sendJson(method: 'DELETE', path: path, authenticated: authenticated);

  @override
  Future<void> deleteVoid(String path, {bool authenticated = true}) async {
    await _sendJson(method: 'DELETE', path: path, authenticated: authenticated);
  }

  @override
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    bool authenticated = true,
  }) =>
      _sendWithAuth(
        path: path,
        authenticated: authenticated,
        execute: (token) => executeMultipartUpload(
          client: _client,
          path: path,
          fieldName: fieldName,
          bytes: bytes,
          filename: filename,
          timeout: _timeout,
          baseUrlOverride: _baseUrl,
          accessToken: token,
        ),
      );

  Future<Map<String, dynamic>> _sendJson({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    required bool authenticated,
  }) =>
      _sendWithAuth(
        path: path,
        authenticated: authenticated,
        execute: (token) => _executeHttp(
          method: method,
          path: path,
          queryParameters: queryParameters,
          body: body,
          accessToken: token,
        ),
      );

  Future<Map<String, dynamic>> _sendWithAuth({
    required String path,
    required bool authenticated,
    required Future<http.Response> Function(String? accessToken) execute,
  }) async {
    String? accessToken;
    String? refreshToken;

    if (authenticated) {
      var tokens = await _storage.readTokens();
      if (tokens == null) throw AppException.unauthorized();
      if (tokens.isExpired && path != ApiEndpoints.authRefresh) {
        tokens = await _refreshTokensSingleFlight(tokens.refreshToken);
      }
      accessToken = tokens.accessToken;
      refreshToken = tokens.refreshToken;
    }

    var response = await execute(accessToken);

    if (authenticated &&
        response.statusCode == 401 &&
        refreshToken != null &&
        path != ApiEndpoints.authRefresh) {
      final refreshed = await _refreshTokensSingleFlight(refreshToken);
      response = await execute(refreshed.accessToken);
    }

    return parseApiResponse(response);
  }

  Future<http.Response> _executeHttp({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    String? accessToken,
  }) async {
    final uri = AppEnv.buildUri(
      path,
      baseUrlOverride: _baseUrl,
      queryParameters: queryParameters,
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (accessToken != null && accessToken.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };
    final encodedBody = body != null ? jsonEncode(body) : null;

    try {
      final future = switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'POST' => _client.post(uri, headers: headers, body: encodedBody),
        'PUT' => _client.put(uri, headers: headers, body: encodedBody),
        'PATCH' => _client.patch(uri, headers: headers, body: encodedBody),
        'DELETE' => _client.delete(uri, headers: headers, body: encodedBody),
        _ => throw StateError('Unsupported HTTP method: $method'),
      };
      return await future.timeout(_timeout);
    } on TimeoutException {
      throw AppException.timeout();
    } on AppException {
      rethrow;
    } catch (error) {
      AppLogger.warning(
        'HTTP transport failure on $method $path',
        tag: 'ApiClientService',
        error: error,
      );
      throw AppException.network();
    }
  }

  Future<AuthTokensModel> _refreshTokensSingleFlight(String refreshToken) async {
    if (_refreshInFlight != null) return _refreshInFlight!;
    final future = _performRefresh(refreshToken);
    _refreshInFlight = future;
    try {
      return await future;
    } finally {
      _refreshInFlight = null;
    }
  }

  Future<AuthTokensModel> _performRefresh(String refreshToken) async {
    try {
      final response = await _executeHttp(
        method: 'POST',
        path: ApiEndpoints.authRefresh,
        body: <String, dynamic>{'refreshToken': refreshToken},
      );
      final newTokens = AuthTokensModel.fromJson(parseApiResponse(response));
      await _storage.saveTokens(newTokens);
      return newTokens;
    } on AppException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _storage.clearTokens();
        throw AppException.sessionExpired();
      }
      rethrow;
    } catch (error) {
      throw AppException.fromError(error);
    }
  }

  @override
  void dispose() => _client.close();
}
