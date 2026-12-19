import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/api/api_response.dart';
import 'package:civic_connect/utils/app_logger.dart';

/// Callback providing the current authentication token, if any.
typedef TokenProvider = FutureOr<String?> Function();

/// Callback type alias for void notifications without importing Flutter UI.
typedef VoidCallback = void Function();

/// Centralized, cross-platform HTTP helper for all repositories.
///
/// Uses `package:http` so requests work consistently across Android, iOS,
/// desktop, and Flutter Web. Handles base URL resolution, query parameters,
/// JSON encoding/decoding, authorization headers, timeouts, connection errors,
/// and centralized HTTP status-code mapping.
class ApiBaseHelper {
  /// Base URL used when resolving relative endpoint paths.
  final String baseUrl;

  /// Timeout applied to every HTTP request.
  final Duration timeout;

  /// Optional callback invoked before each request to fetch an auth token.
  final TokenProvider? tokenProvider;

  /// Optional callback invoked when a 401 Unauthorized response is received.
  final VoidCallback? onUnauthorized;

  /// Optional injected HTTP client (for example, a shared [http.Client] or
  /// a test `MockClient`).
  final http.Client? client;

  /// Creates an [ApiBaseHelper].
  ///
  /// Supply an optional [client]; otherwise a short-lived client is created per
  /// call.
  ApiBaseHelper({
    this.baseUrl = ApiConst.baseUrl,
    this.timeout = ApiConst.connectTimeout,
    this.tokenProvider,
    this.onUnauthorized,
    this.client,
  });

  /// Executes an HTTP GET request.
  Future<ApiResponse<dynamic>> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'GET',
      endpoint: endpoint,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
    );
  }

  /// Executes an HTTP POST request.
  Future<ApiResponse<dynamic>> post(
    String endpoint, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'POST',
      endpoint: endpoint,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
    );
  }

  /// Executes an HTTP PUT request.
  Future<ApiResponse<dynamic>> put(
    String endpoint, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'PUT',
      endpoint: endpoint,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
    );
  }

  /// Executes an HTTP PATCH request.
  Future<ApiResponse<dynamic>> patch(
    String endpoint, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'PATCH',
      endpoint: endpoint,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
    );
  }

  /// Executes an HTTP DELETE request.
  Future<ApiResponse<dynamic>> delete(
    String endpoint, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'DELETE',
      endpoint: endpoint,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
    );
  }

  /// Resolves [endpoint] against [baseUrl] and appends [queryParameters].
  Uri buildUri(String endpoint, [Map<String, dynamic>? queryParameters]) {
    final resolved =
        endpoint.startsWith('http://') || endpoint.startsWith('https://')
        ? Uri.parse(endpoint)
        : Uri.parse(
            '${_trimTrailingSlash(baseUrl)}/${_trimLeadingSlash(endpoint)}',
          );

    if (queryParameters == null || queryParameters.isEmpty) {
      return resolved;
    }

    final stringParams = <String, String>{
      ...resolved.queryParameters,
      for (final entry in queryParameters.entries)
        if (entry.value != null) entry.key: entry.value.toString(),
    };
    return resolved.replace(queryParameters: stringParams);
  }

  Future<String> uploadPhoto(List<int> bytes, String filename) async {
    final transport = client ?? http.Client();
    try {
      final request = http.MultipartRequest('POST', buildUri('/uploads'));
      final token = await tokenProvider?.call();
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        http.MultipartFile.fromBytes('photo', bytes, filename: filename),
      );
      final stream = await transport.send(request).timeout(timeout);
      final response = await http.Response.fromStream(stream).timeout(timeout);
      final result = _handleResponse(
        statusCode: response.statusCode,
        rawBody: response.body,
        headers: response.headers,
      );
      return ApiConst.authData(result.data)['imageUrl'] as String;
    } finally {
      if (client == null) transport.close();
    }
  }

  Future<List<Map<String, dynamic>>> pages(
    String path,
    String field, {
    Map<String, dynamic> query = const {},
  }) async {
    final rows = <Map<String, dynamic>>[];
    for (var page = 1; ; page++) {
      final result = await get(
        path,
        queryParameters: {...query, 'page': page, 'limit': 100},
      );
      final data = ApiConst.authData(result.data);
      final rawList = data[field];
      final items = rawList is List
          ? rawList.whereType<Map<String, dynamic>>().toList()
          : const <Map<String, dynamic>>[];
      rows.addAll(items);
      if (data['hasMore'] != true || items.isEmpty) return rows;
    }
  }

  Future<ApiResponse<dynamic>> _send({
    required String method,
    required String endpoint,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    required bool requiresAuth,
  }) async {
    final ownsClient = this.client == null;
    final client = this.client ?? http.Client();
    final stopwatch = Stopwatch()..start();
    final uri = buildUri(endpoint, queryParameters);
    try {
      final token = requiresAuth ? await tokenProvider?.call() : null;
      final mergedHeaders = <String, String>{
        ...ApiConst.defaultHeaders(token: token),
        ...?headers,
      };
      final encodedBody = body == null
          ? null
          : (body is String ? body : jsonEncode(body));

      final response = await switch (method) {
        'GET' => client.get(uri, headers: mergedHeaders),
        'POST' => client.post(uri, headers: mergedHeaders, body: encodedBody),
        'PUT' => client.put(uri, headers: mergedHeaders, body: encodedBody),
        'PATCH' => client.patch(uri, headers: mergedHeaders, body: encodedBody),
        'DELETE' => client.delete(
          uri,
          headers: mergedHeaders,
          body: encodedBody,
        ),
        _ => throw UnsupportedError('Unsupported HTTP method: $method'),
      }.timeout(timeout);

      AppLogger.info(
        '<-- ${response.statusCode} $method $uri (${stopwatch.elapsedMilliseconds}ms)\n'
        '',
        tag: 'API',
      );

      return _handleResponse(
        statusCode: response.statusCode,
        rawBody: response.body,
        headers: response.headers,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException catch (e) {
      AppLogger.error(
        '<-- TIMEOUT $method $uri (${stopwatch.elapsedMilliseconds}ms)',
        error: e,
        tag: 'API',
      );
      throw RequestTimeoutException(details: e);
    } on http.ClientException catch (e) {
      AppLogger.error(
        '<-- NETWORK ERROR $method $uri (${stopwatch.elapsedMilliseconds}ms)',
        error: e,
        tag: 'API',
      );
      throw NetworkException(
        message: e.message.isNotEmpty
            ? e.message
            : 'No internet connection. Please check your network.',
        details: e,
      );
    } on FormatException catch (e) {
      AppLogger.error(
        '<-- FORMAT ERROR $method $uri (${stopwatch.elapsedMilliseconds}ms)',
        error: e,
        tag: 'API',
      );
      throw FormatApiException(details: e);
    } catch (e) {
      AppLogger.error(
        '<-- ERROR $method $uri (${stopwatch.elapsedMilliseconds}ms)',
        error: e,
        tag: 'API',
      );
      throw UnknownApiException(
        message: 'Unexpected error while communicating with server.',
        details: e,
      );
    } finally {
      stopwatch.stop();
      if (ownsClient) {
        client.close();
      }
    }
  }

  ApiResponse<dynamic> _handleResponse({
    required int statusCode,
    required String rawBody,
    required Map<String, String> headers,
  }) {
    dynamic decoded;
    if (rawBody.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(rawBody);
      } on FormatException catch (e) {
        if (statusCode >= 200 && statusCode < 300) {
          throw FormatApiException(
            statusCode: statusCode,
            details: e,
            rawBody: rawBody,
          );
        }
        decoded = rawBody;
      }
    }

    final extractedMessage = _extractMessage(decoded);

    if (statusCode >= 200 && statusCode < 300) {
      return ApiResponse<dynamic>(
        statusCode: statusCode,
        data: decoded,
        message: extractedMessage,
        headers: headers,
        rawBody: rawBody,
      );
    }

    if (statusCode == 401) {
      onUnauthorized?.call();
    }

    throw ApiException.fromStatusCode(
      statusCode,
      message: extractedMessage,
      details: decoded,
      rawBody: rawBody,
    );
  }

  String? _extractMessage(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final candidate =
          decoded['message'] ?? decoded['error'] ?? decoded['detail'];
      if (candidate is String && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
    }
    return null;
  }

  static String _trimTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  static String _trimLeadingSlash(String value) =>
      value.startsWith('/') ? value.substring(1) : value;
}
