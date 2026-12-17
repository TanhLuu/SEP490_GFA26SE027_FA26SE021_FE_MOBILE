import 'invitation_confirmation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/networking_models.dart';
import '../networking_paths.dart';

class ExistingConnectionButton extends StatelessWidget {
  const ExistingConnectionButton({
    super.key,
    required this.connection,
    required this.respond,
    required this.reload,
    this.postTitle,
  });
  final CompanyConnection connection;
  final ValueChanged<String>? respond;
  final VoidCallback reload;
  final String? postTitle;

  @override
  Widget build(BuildContext context) {
    Future<void> open(String tab) async {
      await context.push(
        '${networkingConnectionPath(connection.connectionId)}?tab=$tab',
        extra: tab == 'messages' ? postTitle : null,
      );
      if (context.mounted) reload();
    }

    Widget action(String command, String label) => OutlinedButton(
      onPressed: respond == null
          ? null
          : () async {
              if (command == 'withdraw' || command == 'decline') {
                if (!await confirmInvitationAction(context, command) || !context.mounted) return;
              }
              respond!(command);
            },
      child: Text(label),
    );
    return switch (connection.status) {
      'CONNECTED' => Wrap(
        spacing: 10,
        children: [
          FilledButton(onPressed: () => open('messages'), child: const Text('Nhắn tin')),
          OutlinedButton(onPressed: () => open('meetings'), child: const Text('Đặt lịch hẹn')),
        ],
      ),
      'PENDING' => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            connection.isIncoming
                ? 'Đối tác đã gửi lời mời kết nối.'
                : 'Đang chờ đối tác phản hồi.',
          ),
          Wrap(
            spacing: 10,
            children: [
              if (connection.isIncoming) ...[
                action('accept', 'Đồng ý'),
                action('decline', 'Từ chối'),
              ] else
                action('withdraw', 'Thu hồi lời mời'),
              TextButton(onPressed: () => open('info'), child: const Text('Xem kết nối')),
            ],
          ),
        ],
      ),
      'BLOCKED' => action('unblock', 'Bỏ chặn'),
      _ => const Text('Hiện không thể liên hệ với doanh nghiệp này.'),
    };
  }
}
