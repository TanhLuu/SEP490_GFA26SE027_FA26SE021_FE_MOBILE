import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class RecordedRequest {
  RecordedRequest(this.method, this.path, this.body, this.authorization, [this.query = const {}]);

  final String method;
  final String path;
  final Object? body;
  final String? authorization;
  final Map<String, dynamic> query;
}

typedef FakeHandler = (int status, Object? body) Function(RecordedRequest request);

/// Raw server-sent events body (sent as `text/event-stream`).
class EventStreamBody {
  const EventStreamBody(this.text);
  final String text;
}

class BinaryBody {
  const BinaryBody(this.bytes, this.contentType);
  final Uint8List bytes;
  final String contentType;
}

/// In-memory Dio adapter standing in for the API Gateway; no network access in tests.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.routes);

  final Map<String, FakeHandler> routes;
  final requests = <RecordedRequest>[];

  List<RecordedRequest> callsTo(String route) =>
      requests.where((r) => '${r.method} ${r.path}' == route).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final request = RecordedRequest(
      options.method,
      options.uri.path,
      options.data,
      options.headers['Authorization'] as String?,
      Map<String, dynamic>.from(options.queryParameters),
    );
    requests.add(request);
    final handler = routes['${request.method} ${request.path}'];
    final (status, body) = handler == null ? (404, {'code': 'NOT_FOUND'}) : handler(request);
    if (body is BinaryBody) {
      return ResponseBody.fromBytes(
        body.bytes,
        status,
        headers: {
          Headers.contentTypeHeader: [body.contentType],
        },
      );
    }
    if (body is EventStreamBody) {
      return ResponseBody.fromString(
        body.text,
        status,
        headers: {
          Headers.contentTypeHeader: ['text/event-stream'],
        },
      );
    }
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
