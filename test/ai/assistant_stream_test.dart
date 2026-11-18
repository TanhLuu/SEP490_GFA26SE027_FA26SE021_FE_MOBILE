import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/core/network/server_events.dart';

void main() {
  test('MOB-AI-027 progress is delivered before the answer completes', () async {
    final controller = StreamController<List<int>>();
    final progress = Completer<Map<String, dynamic>>();
    final reading = readServerEvents(
      controller.stream,
      isEventStream: true,
      onDelta: (_) => fail('No unvalidated draft expected'),
      onProgress: (value) => progress.complete(value),
    );
    controller.add(
      utf8.encode('event: progress\ndata: {"stage":"READING","completed":0,"total":3}\n\n'),
    );
    expect((await progress.future)['stage'], 'READING');
    controller.add(utf8.encode('event: done\ndata: {"content":"Validated answer"}\n\n'));
    expect((await reading)['content'], 'Validated answer');
    await controller.close();
  });
  test('MOB-AI-014 SSE handles UTF8 across byte boundaries, CRLF and multiline JSON', () async {
    final data =
        'event: delta\r\ndata: {"text":"Chưa duyệt"}\r\n\r\n'
        'event: done\r\ndata: {"status":"SUCCEEDED",\r\ndata: "content":"Đã xác thực tiếng Việt"}\r\n\r\n';
    final deltas = <String>[];
    final result = await readServerEvents(
      Stream.fromIterable(utf8.encode(data).map((b) => [b])),
      isEventStream: true,
      onDelta: deltas.add,
    );
    expect(result['content'], 'Đã xác thực tiếng Việt');
    expect(deltas, ['Chưa duyệt']);
  });
  test('MOB-AI-015 stream error retains stable backend code', () async {
    final data = 'event: error\ndata: {"code":"AI_ASSISTANT_INVALID_RESPONSE"}\n\n';
    await expectLater(
      readServerEvents(Stream.value(utf8.encode(data)), isEventStream: true, onDelta: (_) {}),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'AI_ASSISTANT_INVALID_RESPONSE')),
    );
  });
  test('MOB-AI-016 JSON fallback retains noEvidence and metadata', () async {
    final result = await readServerEvents(
      Stream.value(utf8.encode('{"noEvidence":true,"citations":[]}')),
      isEventStream: false,
      onDelta: (_) => fail('not a delta'),
    );
    expect(result['noEvidence'], isTrue);
    expect(result['citations'], isEmpty);
  });
  test('MOB-AI-017 stream ending before done is an uncertain network result', () async {
    await expectLater(
      readServerEvents(const Stream.empty(), isEventStream: true, onDelta: (_) {}),
      throwsA(isA<AppFailure>().having((e) => e.category, 'category', FailureCategory.network)),
    );
  });
  test('MOB-AI-018 cancelling after headers closes the waiting stream subscription', () async {
    var closed = false;
    final controller = StreamController<List<int>>(
      onCancel: () {
        closed = true;
      },
    );
    final cancellation = RequestCancellation();
    final reading = readServerEvents(
      controller.stream,
      isEventStream: true,
      onDelta: (_) {},
      cancellation: cancellation,
    );
    final result = expectLater(reading, throwsA(isA<RequestCancelled>()));
    await Future<void>.delayed(Duration.zero);
    cancellation.cancel();
    await result;
    expect(closed, isTrue);
    await controller.close();
  });
  test('MOB-AI-019 cancellation is isolated and a detached listener is not retained', () {
    final first = RequestCancellation(), second = RequestCancellation();
    var notified = 0;
    final detach = first.listen(() {
      notified++;
    });
    detach();
    first.cancel();
    expect(notified, 0);
    expect(second.isCancelled, isFalse);
    expect(first.check, throwsA(isA<RequestCancelled>()));
  });
}
