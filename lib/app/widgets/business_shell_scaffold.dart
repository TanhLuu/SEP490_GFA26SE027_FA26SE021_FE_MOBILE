import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/home/presentation/bloc/home_today_bloc.dart';
import '../theme/app_colors.dart';

import 'business_shell_bottom_navigation.dart';
import 'business_shell_helpers.dart';

class BusinessShellScaffold extends StatelessWidget {
  const BusinessShellScaffold({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Any page past the tabs' own pages may change what "Hôm nay" shows.
    if (!businessNavigation.any((g) => g.items.any((i) => i.path == location))) {
      context.read<HomeTodayBloc>().markStale();
    }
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
