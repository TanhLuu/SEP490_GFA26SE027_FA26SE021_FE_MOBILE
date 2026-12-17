part of 'post_form.dart';

class _PostFeedback extends StatelessWidget {
  const _PostFeedback({
    required this.error,
    required this.command,
    required this.dirty,
    required this.reload,
  });
  final String? error;
  final PostEditorState command;
  final bool dirty;
  final VoidCallback reload;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (command.busy)
        const InlineAlert(message: 'Đang xử lý bài đăng…')
      else if (dirty)
        const InlineAlert(message: 'Có thay đổi chưa lưu.')
      else if (command.message != null)
        InlineAlert(
          tone: command.failure == null ? AlertTone.success : AlertTone.warning,
          message: command.message!,
        ),
      if (error != null) InlineAlert(tone: AlertTone.danger, message: error!),
      if (command.failure != null) ...[
        InlineAlert(tone: AlertTone.danger, message: networkingMessage(command.failure!)),
        if (isVersionConflict(command.failure!))
          TextButton(onPressed: reload, child: const Text('Tải phiên bản mới nhất')),
        if (command.requiresReload)
          TextButton(onPressed: reload, child: const Text('Tải lại bài đăng')),
      ],
    ],
  );
}
