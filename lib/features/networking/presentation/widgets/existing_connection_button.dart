import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

class ExistingConnectionButton extends StatelessWidget {
  const ExistingConnectionButton({super.key, required this.connection});
  final CompanyConnection connection;
  @override
  Widget build(BuildContext context) {
    if (connection.status == 'UNAVAILABLE') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Hiện không thể tiếp tục trao đổi với doanh nghiệp này.'),
          OutlinedButton(
            onPressed: () => context.push(networkingConnectionPath(connection.connectionId)),
            child: const Text('Xem thông tin'),
          ),
        ],
      );
    }
    final connected = connection.status == 'CONNECTED';
    final label = connected
        ? 'Nhắn tin'
        : connection.status == 'PENDING'
        ? connection.isIncoming
              ? 'Phản hồi lời mời'
              : 'Đã gửi lời mời'
        : 'Xem kết nối trước đây';
    return FilledButton(
      onPressed: () => context.push(
        '${networkingConnectionPath(connection.connectionId)}${connected ? '?tab=messages' : ''}',
      ),

      child: Text(label),
    );
  }
}
