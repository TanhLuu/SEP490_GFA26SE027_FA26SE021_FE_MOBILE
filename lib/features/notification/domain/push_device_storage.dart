/// Push opt-in and the device registered for an account, kept on the device.
final class PushDeviceBinding {
  const PushDeviceBinding(this.accountId, this.deviceId);
  final String accountId;
  final String deviceId;
}

abstract interface class PushDeviceStorage {
  /// Whether this phone should receive pushes; null until the first sign-in on it.
  Future<bool?> optedIn();
  Future<void> setOptedIn(bool enabled);
  Future<PushDeviceBinding?> binding();
  Future<void> saveBinding(PushDeviceBinding? binding);
}
