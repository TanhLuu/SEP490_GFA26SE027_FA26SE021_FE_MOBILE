import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'bloc/notification_inbox_bloc.dart';

class NotificationDeleteAction extends StatelessWidget {
  const NotificationDeleteAction({super.key, required this.state});
  final NotificationInboxState state;

  Future<void> _confirm(BuildContext context, DateTime before) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa tất cả thông báo?'),
        content: const Text(
          'Xóa vĩnh viễn toàn bộ thông báo hiện có trong hộp thư của bạn, gồm đã đọc và chưa đọc. Không thể khôi phục.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa vĩnh viễn'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<NotificationInboxBloc>().ask(NotificationInboxDeleteAllRequested(before));
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: TextButton.icon(
      onPressed: !state.busy && state.items.isNotEmpty && state.asOf != null
          ? () => _confirm(context, state.asOf!)
          : null,
      icon: const Icon(Icons.delete_outline),
      label: const Text('Xóa tất cả'),
    ),
  );
}
