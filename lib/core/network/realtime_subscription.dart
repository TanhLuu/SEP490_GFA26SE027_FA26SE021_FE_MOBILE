/// Handle returned by [RealtimeHub.listen]; cancelling leaves the server group and removes the handler.
abstract interface class RealtimeSubscription {
  /// Whether events reach the listener right now; callers poll over HTTP while they do not.
  bool get live;
  Future<void> cancel();
}
