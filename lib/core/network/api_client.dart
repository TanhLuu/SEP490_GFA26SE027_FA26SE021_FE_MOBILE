import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../error/app_failure.dart';
import 'request_cancellation.dart';
import 'server_events.dart';
import 'api_failure.dart';

/// Auth supplies tokens and coordinates refresh without exposing storage details to HTTP.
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

  Future<dynamic> get(
    String path, {
    Map<String, Object?>? query,
    bool authenticated = false,
    RequestCancellation? cancellation,
  }) => _cancellable(
    cancellation,
    (token) =>
        _request('GET', path, query: query, authenticated: authenticated, cancelToken: token),
  );

  Future<dynamic> post(
    String path, {
    Object? body,
    Duration? receiveTimeout,
    Map<String, Object?>? query,
    bool authenticated = false,
    bool replayOnUnauthorized = true,
    RequestCancellation? cancellation,
  }) => _cancellable(
    cancellation,
    (token) => _request(
      'POST',
      path,
      body: body,
      receiveTimeout: receiveTimeout,
      query: query,
      authenticated: authenticated,
      replayOnUnauthorized: replayOnUnauthorized,
      cancelToken: token,
    ),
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

  /// Reads SSE (provisional delta, final done, error) or a complete JSON fallback.
  Future<dynamic> postEvents(
    String path, {
    Object? body,
    required void Function(String text) onDelta,
    void Function(Map<String, dynamic>)? onProgress,
    Duration? receiveTimeout,
    bool replayOnUnauthorized = false,
    RequestCancellation? cancellation,
  }) => _cancellable(cancellation, (token) async {
    final response =
        await _request(
              'POST',
              path,
              body: body,
              authenticated: true,
              replayOnUnauthorized: replayOnUnauthorized,
              responseType: ResponseType.stream,
              receiveTimeout: receiveTimeout,
              cancelToken: token,
            )
            as ResponseBody;
    try {
      final type = response.headers[Headers.contentTypeHeader]?.join(',') ?? '';
      return await readServerEvents(
        response.stream,
        isEventStream: type.contains('text/event-stream'),
        onDelta: onDelta,
        onProgress: onProgress,
        cancellation: cancellation,
      );
    } on DioException catch (error) {
      cancellation?.check();
      throw apiFailure(error);
    }
  });

  Future<dynamic> _cancellable(
    RequestCancellation? cancellation,
    Future<dynamic> Function(CancelToken?) action,
  ) async {
    cancellation?.check();
    final token = cancellation == null ? null : CancelToken();
    final detach = cancellation?.listen(() => token!.cancel());
    try {
      return await action(token);
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) throw const RequestCancelled();
      rethrow;
    } finally {
      detach?.call();
    }
  }

  /// Refresh only for a session challenge, never for a business password/MFA failure.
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
    CancelToken? cancelToken,
  }) async {
    if (!authenticated) {
      return _send(method, path, body, query, null, responseType, receiveTimeout, cancelToken);
    }

    final tokens = _tokens;
    final token = await tokens?.validAccessToken();
    if (tokens == null || token == null) {
      await tokens?.onAuthenticationLost();
      throw const AppFailure(FailureCategory.unauthorized, statusCode: 401);
    }
    try {
      return await _send(
        method,
        path,
        body,
        query,
        token,
        responseType,
        receiveTimeout,
        cancelToken,
      );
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
        return await _send(
          method,
          path,
          body,
          query,
          rotated,
          responseType,
          receiveTimeout,
          cancelToken,
        );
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
    CancelToken? cancelToken,
  ) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        cancelToken: cancelToken,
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
      if (CancelToken.isCancel(error)) throw const RequestCancelled();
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
      throw apiFailure(error);
    }
  }

  String _correlationId() {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    return 'mobile-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }
}
