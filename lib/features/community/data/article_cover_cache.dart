import 'dart:typed_data';
import '../../../core/error/app_failure.dart';

typedef _CoverKey = (String, String, String, String, String);

/// Private in-memory thumbnails only. Ownership is the repository, never a static application map.
class ArticleCoverCache {
  ArticleCoverCache({
    this.maxBytes = 16 * 1024 * 1024,
    this.maxEntries = 64,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;
  final int maxBytes, maxEntries;
  final DateTime Function() _clock;
  final _entries = <_CoverKey, (Uint8List, DateTime)>{};
  final _pending = <_CoverKey, Future<Uint8List>>{};
  int _bytes = 0, _generation = 0;
  int get bytes => _bytes;

  void clear() {
    _generation++;
    _entries.clear();
    _pending.clear();
    _bytes = 0;
  }

  Future<Uint8List> read(
    String session,
    String company,
    String tenant,
    String article,
    String file,
    Future<Uint8List> Function() load,
  ) {
    final key = (session, company, tenant, article, file);
    final old = _entries.remove(key);
    if (old != null) {
      _bytes -= old.$1.length;
      if (_clock().isBefore(old.$2)) {
        _entries[key] = old;
        _bytes += old.$1.length;
        return Future.value(old.$1);
      }
    }
    final existing = _pending[key];
    if (existing != null) return existing;
    final generation = _generation;
    final future = () async {
      try {
        final value = await load();
        if (generation != _generation) throw const AppFailure(FailureCategory.unauthorized);
        if (value.length <= maxBytes && maxEntries > 0) {
          while (_entries.isNotEmpty &&
              (_bytes + value.length > maxBytes || _entries.length >= maxEntries)) {
            _bytes -= _entries.remove(_entries.keys.first)!.$1.length;
          }
          _entries[key] = (value, _clock().add(const Duration(seconds: 60)));
          _bytes += value.length;
        }
        return value;
      } on AppFailure catch (failure) {
        if (failure.category == FailureCategory.unauthorized ||
            failure.category == FailureCategory.forbidden) {
          clear();
        }
        rethrow;
      } finally {
        if (generation == _generation) _pending.remove(key);
      }
    }();
    _pending[key] = future;
    return future;
  }
}
