import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/status_message_view.dart';
import '../../features/auth/presentation/auth_route_paths.dart';

/// An address the app does not have, such as an old link.
class UnknownPage extends StatelessWidget {
  const UnknownPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StatusMessageView(
      icon: Icons.explore_off_outlined,
      title: 'Không tìm thấy trang này',
      message: 'Đường dẫn đã cũ hoặc không còn dùng nữa.',
      actions: [
        FilledButton(
          onPressed: () => context.go(AuthRoutePaths.splash),
          child: const Text('Về trang chính'),
        ),
      ],
    ),
  );
}
