import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class CapturedRequest {
  CapturedRequest(RequestOptions options)
    : method = options.method,
      uri = options.uri,
      body = options.data,
      headers = Map<String, dynamic>.from(options.headers);
  final String method;
  final Uri uri;
  final Object? body;
  final Map<String, dynamic> headers;
  Object? get authorization => headers.entries
      .where((entry) => entry.key.toLowerCase() == 'authorization')
      .firstOrNull
      ?.value;
}

String _target(Uri uri) {
  final keys = uri.queryParameters.keys.toList()..sort();
  return Uri(
    path: uri.path,
    queryParameters: keys.isEmpty ? null : {for (final key in keys) key: uri.queryParameters[key]!},
  ).toString();
}

class _Reply {
  _Reply(this.method, this.path, this.body, this.status, this.failure);
  final String method, path;
  final FutureOr<Object?> Function() body;
  final int status;
  final DioExceptionType? failure;
}

/// Replaces only Dio's wire adapter. No socket, repository, Bloc or session is faked.
class HttpGateway implements HttpClientAdapter {
  final requests = <CapturedRequest>[];
  final _replies = <_Reply>[];
  final _unexpected = <String>[];

  void reply(String method, String path, Object? body, {int status = 200}) =>
      expectReply(method, path, () => body, status: status);

  void expectReply(
    String method,
    String path,
    FutureOr<Object?> Function() body, {
    int status = 200,
    DioExceptionType? failure,
  }) {
    _replies.add(_Reply(method, _target(Uri.parse(path)), body, status, failure));
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(CapturedRequest(options));
    final path = _target(options.uri);
    final index = _replies.indexWhere((r) => r.method == options.method && r.path == path);
    if (index < 0) {
      _unexpected.add('${options.method} $path');
      throw StateError('HTTP request was not declared by this test');
    }
    final reply = _replies.removeAt(index);
    if (reply.failure != null) {
      throw DioException(
        requestOptions: options,
        type: reply.failure!,
        message: 'Simulated transport failure',
      );
    }
    final body = await reply.body();
    return ResponseBody.fromString(
      reply.status == 204 ? '' : jsonEncode(body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  void assertDone() {
    expect(_unexpected, isEmpty, reason: 'Unexpected HTTP requests');
    expect(_replies.map((r) => '${r.method} ${r.path}'), isEmpty, reason: 'Missing HTTP requests');
  }

  @override
  void close({bool force = false}) {}
}
