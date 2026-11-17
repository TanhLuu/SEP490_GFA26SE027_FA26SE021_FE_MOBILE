import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';

class PendingAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    started.complete();
    await cancelFuture;
    throw DioException(requestOptions: options, type: DioExceptionType.cancel);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('MOB-AI-024 owner cancellation reaches Dio while HTTP headers are pending', () async {
    final adapter = PendingAdapter(), cancellation = RequestCancellation();
    final dio = Dio()..httpClientAdapter = adapter;
    final api = ApiClient(baseUrl: 'http://localhost:5001', dio: dio);
    final request = api.get('/pending', cancellation: cancellation);
    final result = expectLater(request, throwsA(isA<RequestCancelled>()));
    await adapter.started.future;
    cancellation.cancel();
    await result;
    expect(adapter.calls, 1);
    dio.close(force: true);
  });
  test('MOB-AI-025 an already cancelled owner never starts a network call', () async {
    final adapter = PendingAdapter(), cancellation = RequestCancellation()..cancel();
    final dio = Dio()..httpClientAdapter = adapter;
    final api = ApiClient(baseUrl: 'http://localhost:5001', dio: dio);
    await expectLater(
      api.get('/pending', cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    expect(adapter.calls, 0);
    dio.close(force: true);
  });
}
