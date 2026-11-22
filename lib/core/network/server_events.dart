import 'dart:async';
import 'dart:convert';
import '../error/app_failure.dart';
import 'request_cancellation.dart';

/// Reads a final SSE result; stopping/cancelling always closes the subscription.
Future<dynamic> readServerEvents(
  Stream<List<int>> stream, {
  required bool isEventStream,
  required void Function(String) onDelta,
  void Function(Map<String, dynamic>)? onProgress,
  RequestCancellation? cancellation,
}) async {
  final lines = StreamIterator(utf8.decoder.bind(stream).transform(const LineSplitter()));
  final detach = cancellation?.listen(() {
    unawaited(lines.cancel());
  });
  final data = <String>[];
  String? name;
  try {
    cancellation?.check();
    if (!isEventStream) {
      final json = StringBuffer();
      while (await lines.moveNext()) {
        json.writeln(lines.current);
      }
      cancellation?.check();
      return jsonDecode(json.toString());
    }
    while (await lines.moveNext()) {
      cancellation?.check();
      final line = lines.current;
      if (line.startsWith('event:')) {
        name = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      } else if (line.isEmpty && data.isNotEmpty) {
        final event = jsonDecode(data.join('\n'));
        data.clear();
        final current = name;
        name = null;
        if (current == 'done') return event;
        if (current == 'error') {
          throw AppFailure(
            FailureCategory.unexpected,
            code: event is Map && event['code'] is String ? event['code'] as String : null,
          );
        }
        if (current == 'progress' && event is Map<String, dynamic>) onProgress?.call(event);
        if (current == 'delta' && event is Map && event['text'] is String) {
          onDelta(event['text'] as String);
        }
      }
    }
    cancellation?.check();
    throw const AppFailure(FailureCategory.network);
  } on FormatException {
    throw const AppFailure(FailureCategory.unexpected);
  } finally {
    detach?.call();
    await lines.cancel();
  }
}
