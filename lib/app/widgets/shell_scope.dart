import 'package:flutter/material.dart';

import 'business_shell_helpers.dart';

/// Where the current page sits in the Business navigation; read by [businessAppBar].
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.location, required super.child});
  final String location;

  int get group => businessShellGroupOf(location);
  bool get root => isShellRoot(location);

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => oldWidget.location != location;
}
