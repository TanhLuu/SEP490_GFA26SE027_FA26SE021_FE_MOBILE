/// Handle returned by [RealtimeHub.listen]; cancelling leaves the server group and removes the handler.
abstract interface class RealtimeSubscription {
  Future<void> cancel();
}
