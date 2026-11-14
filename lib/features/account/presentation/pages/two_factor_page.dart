export '../widgets/two_factor_factor_view.dart';
export '../widgets/two_factor_status_card.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/account_repository.dart';
import '../bloc/account_cubits.dart';

import '../widgets/two_factor_factor_view.dart';

/// TOTP self-service following the IAM lifecycle: setup (password) → confirm (code) → recovery
/// codes; regenerate codes or disable (password + recent MFA). Enabling or disabling revokes every
/// session in IAM, so the app then returns to login.
class TwoFactorPage extends StatelessWidget {
  const TwoFactorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TwoFactorCubit(context.read<AccountRepository>())..load(),
      child: const TwoFactorFactorView(),
    );
  }
}
