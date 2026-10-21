import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The light/dark choice of this device: follow the system (default), always light or always dark.
/// Kept on the device only; failing storage just means the choice is not remembered.
class AppearanceController extends ValueNotifier<ThemeMode> {
  AppearanceController({this.storage}) : super(ThemeMode.system);

  static const _key = 'bizconnect.appearance';
  final FlutterSecureStorage? storage;

  Future<void> load() async {
    try {
      final saved = await storage?.read(key: _key);
      value = ThemeMode.values.firstWhere((m) => m.name == saved, orElse: () => ThemeMode.system);
    } catch (_) {}
  }

  Future<void> choose(ThemeMode mode) async {
    value = mode;
    try {
      await storage?.write(key: _key, value: mode.name);
    } catch (_) {}
  }
}

/// Gives pages (the account page) the [AppearanceController].
class AppearanceScope extends InheritedNotifier<AppearanceController> {
  const AppearanceScope({super.key, required AppearanceController controller, required super.child})
    : super(notifier: controller);

  static AppearanceController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppearanceScope>()?.notifier;
}
