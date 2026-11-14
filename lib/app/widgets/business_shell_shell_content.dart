import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

import 'business_shell_bottom_navigation.dart';
import 'business_shell_helpers.dart';

class BusinessShellShellContent extends StatelessWidget {
  const BusinessShellShellContent({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.scaffold,
      body: child,
      bottomNavigationBar: keyboard
          ? null
          : BusinessShellBottomNavigation(
              key: const ValueKey('business-bottom-navigation'),
              selected: businessShellGroupOf(location),
            ),
    );
  }
}
