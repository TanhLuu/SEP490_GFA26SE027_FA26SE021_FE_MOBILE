/// Device push channel (Firebase on Android); the app never sees push tokens.
enum PushPermission { allowed, denied, undecided }

abstract interface class NativeMobilePush {
  Future<bool> initialize();
  Future<PushPermission> permission({bool request = false});
  Future<void> register();
  Future<void> unregister();
  Stream<String> get registered;
  Stream<String> get opened;
  Stream<void> get arrived;
  Future<void> dispose();
}
