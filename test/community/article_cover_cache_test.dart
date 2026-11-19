import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/data/article_cover_cache.dart';

void main() {
  test('covers coalesce downloads, expire, and separate session/company/tenant', () async {
    var now = DateTime.utc(2026, 11, 19), calls = 0;
    final cache = ArticleCoverCache(clock: () => now);
    final waiting = Completer<Uint8List>();
    Future<Uint8List> read(String session, String company, String tenant, {bool wait = false}) =>
        cache.read(session, company, tenant, 'article', 'file', () {
          calls++;
          return wait ? waiting.future : Future.value(Uint8List(2));
        });
    final first = read('s', 'c', 't', wait: true);
    final duplicate = read('s', 'c', 't', wait: true);
    expect(calls, 1);
    waiting.complete(Uint8List(2));
    await Future.wait([first, duplicate]);
    await read('s', 'c', 't');
    expect(calls, 1);
    await read('s', 'c', 'other');
    await read('s', 'other', 't');
    await read('other', 'c', 't');
    expect(calls, 4);
    now = now.add(const Duration(seconds: 61));
    await read('s', 'c', 't');
    expect(calls, 5);
  });

  test(
    'LRU respects byte budget, does not retain failures, and rejects replies from a cleared session',
    () async {
      final cache = ArticleCoverCache(maxBytes: 4, maxEntries: 2);
      var calls = 0;
      Future<Uint8List> read(String id) => cache.read('s', 'c', 't', 'a', id, () async {
        calls++;
        return Uint8List(3);
      });
      await read('1');
      await read('2');
      await read('1');
      expect(calls, 3);
      expect(cache.bytes, 3);
      await expectLater(
        cache.read('s', 'c', 't', 'a', 'error', () async {
          throw const AppFailure(FailureCategory.network);
        }),
        throwsA(isA<AppFailure>()),
      );
      await read('error');
      final waiting = Completer<Uint8List>();
      final late = cache.read('s', 'c', 't', 'a', 'late', () => waiting.future);
      final rejected = expectLater(late, throwsA(isA<AppFailure>()));
      cache.clear();
      waiting.complete(Uint8List(3));
      await rejected;
      expect(cache.bytes, 0);
    },
  );
}
