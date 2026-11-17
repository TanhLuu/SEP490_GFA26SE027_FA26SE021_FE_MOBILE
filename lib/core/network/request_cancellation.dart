/// A request's owner can cancel it without depending on an HTTP implementation.
class RequestCancellation {
  bool _cancelled = false;
  final _listeners = <void Function()>{};
  bool get isCancelled => _cancelled;

  void Function() listen(void Function() listener) {
    if (_cancelled) {
      listener();
      return () {};
    }
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in List.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }

  void check() {
    if (_cancelled) throw const RequestCancelled();
  }
}

class RequestCancelled implements Exception {
  const RequestCancelled();
}
