import 'dart:async';
import 'dart:collection';
import '../../../../core/network/request_id.dart';
import '../../domain/networking_repository.dart';

// Weakly scoped to the repository, bounded in size/time, and keyed by company + snapshot.
final _caches = Expando<_ExplanationCache>();

class _ExplanationCache {
  final rows = <String, ({DateTime at, String text})>{};
  final pending = <String, Future<String>>{};
  Future<String> load(String key, Future<String> Function() request) {
    final previous = rows[key];
    if (previous != null && DateTime.now().difference(previous.at) < const Duration(minutes: 5)) {
      return Future.value(previous.text);
    }
    return pending.putIfAbsent(
      key,
      () => _pool
          .run(request)
          .then((value) {
            rows.remove(key);
            rows[key] = (at: DateTime.now(), text: value);
            while (rows.length > 100) {
              rows.remove(rows.keys.first);
            }
            return value;
          })
          .whenComplete(() {
            pending.remove(key);
          }),
    );
  }
}

final _pool = _RequestPool();

class _RequestPool {
  int active = 0;
  final waiting = Queue<Completer<void>>();
  Future<T> run<T>(Future<T> Function() request) async {
    if (active >= 2) {
      final ready = Completer<void>();
      waiting.add(ready);
      await ready.future;
    } else {
      active++;
    }
    try {
      return await request();
    } finally {
      if (waiting.isEmpty) {
        active--;
      } else {
        waiting.removeFirst().complete();
      }
    }
  }
}

abstract final class RecommendationExplanationCache {
  static Future<String> read(
    NetworkingRepository repository,
    String company,
    String tenant,
    String need,
    String partner,
    String snapshot,
  ) {
    final cache = _caches[repository] ??= _ExplanationCache();
    final key = [company, tenant, need, partner, snapshot].join(':');
    return cache.load(
      key,
      () => repository.explainRecommendation(company, need, tenant, partner, newClientRequestId()),
    );
  }
}
