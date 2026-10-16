import 'dart:math';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../error/app_failure.dart';

/// Implemented by core/auth. Keeps the HTTP layer free of storage/session details while letting it
/// attach the Bearer token and coordinate one refresh on 401.
abstract interface class AccessTokenSource {
  /// A non-expired access token, refreshing first if needed; null when no session exists.
  Future<String?> validAccessToken();

  /// Single-flight token rotation; null when IAM rejected the refresh token.
  Future<String?> refreshAccessToken();

  /// Called when an authenticated request cannot be authorized any more.
  Future<void> onAuthenticationLost();
}

/// Single entry point for API Gateway calls. Every error surfaces as [AppFailure].
/// No request/response logging is installed: bodies contain passwords and tokens.
class ApiClient {
  ApiClient({required String baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 20),
            ),
          ) {
    _dio.options
      ..baseUrl = baseUrl
      ..contentType = Headers.jsonContentType
      ..responseType = ResponseType.json
      ..headers['Accept'] = 'application/json';
  }

  final Dio _dio;
  AccessTokenSource? _tokens;
  final Random _random = Random.secure();

  /// Wires the session after construction (the session itself calls IAM through this client).
  set tokens(AccessTokenSource source) => _tokens = source;

  Future<dynamic> get(String path, {Map<String, Object?>? query, bool authenticated = false}) =>
      _request('GET', path, query: query, authenticated: authenticated);

  Future<dynamic> post(
    String path, {
    Object? body,
    Duration? receiveTimeout,
    Map<String, Object?>? query,
    bool authenticated = false,
    bool replayOnUnauthorized = true,
  }) => _request(
    'POST',
    path,
    body: body,
    receiveTimeout: receiveTimeout,
    query: query,
    authenticated: authenticated,
    replayOnUnauthorized: replayOnUnauthorized,
  );

  Future<dynamic> put(
    String path, {
    Object? body,
    bool authenticated = false,
    bool replayOnUnauthorized = false,
  }) => _request(
    'PUT',
    path,
    body: body,
    authenticated: authenticated,
    replayOnUnauthorized: replayOnUnauthorized,
  );

  Future<dynamic> patch(String path, {Object? body, bool authenticated = false}) =>
      _request('PATCH', path, body: body, authenticated: authenticated);

  /// DELETE may carry a JSON body (IAM `DELETE /api/accounts/me/mfa/totp` requires one).
  Future<dynamic> delete(
    String path, {
    Object? body,
    bool authenticated = false,
    bool replayOnUnauthorized = true,
  }) => _request(
    'DELETE',
    path,
    body: body,
    authenticated: authenticated,
    replayOnUnauthorized: replayOnUnauthorized,
  );

  Future<dynamic> upload(String path, FormData body, {bool replace = false}) => _request(
    replace ? 'PUT' : 'POST',
    path,
    body: body,
    authenticated: true,
    replayOnUnauthorized: false,
  );

  Future<Uint8List> download(String path) async => Uint8List.fromList(
    (await _request('GET', path, authenticated: true, responseType: ResponseType.bytes))
        as List<int>,
  );

  /// Server-sent events endpoint: `delta` pieces while the server writes, then `done` or `error`.
  /// [onDelta] receives provisional text; the returned `done` payload replaces it. A JSON response
  /// (server answered without streaming) is returned as is.
  Future<dynamic> postEvents(
    String path, {
    Object? body,
    required void Function(String text) onDelta,
    Duration? receiveTimeout,
    bool replayOnUnauthorized = false,
  }) async {
    final response =
        await _request(
              'POST',
              path,
              body: body,
              authenticated: true,
              replayOnUnauthorized: replayOnUnauthorized,
              responseType: ResponseType.stream,
              receiveTimeout: receiveTimeout,
            )
            as ResponseBody;
    final decoded = utf8.decoder.bind(response.stream);
    try {
      final type = response.headers[Headers.contentTypeHeader]?.join(',') ?? '';
      if (!type.contains('text/event-stream')) return jsonDecode(await decoded.join());
      String? name;
      final data = StringBuffer();
      await for (final line in decoded.transform(const LineSplitter())) {
        if (line.startsWith('event:')) {
          name = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          data.write(line.substring(5).trimLeft());
        } else if (line.isEmpty && name != null) {
          final event = jsonDecode(data.toString());
          data.clear();
          final current = name;
          name = null;
          switch (current) {
            case 'delta':
              if (event is Map && event['text'] is String) onDelta(event['text'] as String);
            case 'done':
              return event;
            case 'error':
              throw AppFailure(
                FailureCategory.unexpected,
                code: event is Map && event['code'] is String ? event['code'] as String : null,
              );
          }
        }
      }
    } on FormatException {
      throw const AppFailure(FailureCategory.unexpected);
    } on DioException catch (error) {
      throw _toFailure(error);
    }
    // The stream ended without a final answer.
    throw const AppFailure(FailureCategory.unexpected);
  }

  /// Only a bearer challenge means the session itself failed. IAM also answers 401 for business
  /// outcomes (`CURRENT_PASSWORD_INVALID`, `MFA_INVALID_CODE`, `MFA_REAUTHENTICATION_REQUIRED`…);
  /// refreshing and replaying those would sign the user out and could replay a one-time code.
  static bool _isSessionRejection(AppFailure failure) =>
      failure.statusCode == 401 &&
      (failure.code == null || failure.code == 'UNAUTHORIZED' || failure.code == 'UNAUTHENTICATED');

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? query,
    required bool authenticated,
    bool replayOnUnauthorized = true,
    ResponseType responseType = ResponseType.json,
    Duration? receiveTimeout,
  }) async {
    if (!authenticated) return _send(method, path, body, query, null, responseType, receiveTimeout);

    final tokens = _tokens;
    final token = await tokens?.validAccessToken();
    if (tokens == null || token == null) {
      await tokens?.onAuthenticationLost();
      throw const AppFailure(FailureCategory.unauthorized, statusCode: 401);
    }
    try {
      return await _send(method, path, body, query, token, responseType, receiveTimeout);
    } on AppFailure catch (failure) {
      if (!_isSessionRejection(failure)) rethrow;
      // Retry exactly once with a rotated token; never loop on repeated 401 or on 403.
      final rotated = await tokens.refreshAccessToken();
      if (rotated == null) {
        await tokens.onAuthenticationLost();
        rethrow;
      }
      if (!replayOnUnauthorized) rethrow;
      try {
        return await _send(method, path, body, query, rotated, responseType, receiveTimeout);
      } on AppFailure catch (retryFailure) {
        if (_isSessionRejection(retryFailure)) await tokens.onAuthenticationLost();
        rethrow;
      }
    }
  }

  Future<dynamic> _send(
    String method,
    String path,
    Object? body,
    Map<String, Object?>? query,
    String? accessToken,
    ResponseType responseType,
    Duration? receiveTimeout,
  ) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query == null
            ? null
            : {
                for (final entry in query.entries)
                  if (entry.value != null) entry.key: entry.value,
              },
        options: Options(
          method: method,
          responseType: responseType,
          receiveTimeout: receiveTimeout,
          contentType: body is FormData
              ? Headers.multipartFormDataContentType
              : Headers.jsonContentType,
          headers: {
            'X-Correlation-ID': _correlationId(),
            if (accessToken != null) 'Authorization': 'Bearer $accessToken',
          },
        ),
      );
      return response.data;
    } on DioException catch (error) {
      // A streamed request's error body is still a stream; read it so its problem code is kept.
      final failed = error.response;
      if (failed != null && failed.data is ResponseBody) {
        final bytes = <int>[];
        try {
          await for (final chunk in (failed.data as ResponseBody).stream) {
            bytes.addAll(chunk);
            if (bytes.length > 65536) break;
          }
        } catch (_) {}
        failed.data = bytes;
      }
      throw _toFailure(error);
    }
  }

  String _correlationId() {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    return 'mobile-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  static AppFailure _toFailure(DioException error) {
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.connectionError => const AppFailure(FailureCategory.network),
        _ => const AppFailure(FailureCategory.unexpected),
      };
    }
    final status = response.statusCode ?? 0;
    dynamic data = response.data;
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {
        data = null;
      }
    }
    final code = data is Map && data['code'] is String ? data['code'] as String : null;
    return AppFailure(AppFailure.categoryForStatus(status), code: code, statusCode: status);
  }
}
