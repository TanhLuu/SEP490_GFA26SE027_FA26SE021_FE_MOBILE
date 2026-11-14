import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../auth_route_paths.dart';

class PasswordRecoveryBackToLogin extends StatelessWidget {
  const PasswordRecoveryBackToLogin({super.key, this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: enabled ? () => context.go(AuthRoutePaths.login) : null,
    icon: const Icon(Icons.arrow_back_rounded, size: 18),
    label: const Text('Quay lại đăng nhập'),
  );
}
