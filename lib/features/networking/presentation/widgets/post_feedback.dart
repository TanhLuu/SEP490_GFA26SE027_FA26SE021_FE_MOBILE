part of 'post_form.dart';

class _PostFeedback extends StatelessWidget {
  const _PostFeedback({required this.error, required this.command, required this.reload});
  final String? error;
  final CommandState<BusinessNeed> command;
  final VoidCallback reload;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (error != null) InlineAlert(tone: AlertTone.danger, message: error!),
      if (command.failure != null) ...[
        InlineAlert(tone: AlertTone.danger, message: networkingMessage(command.failure!)),
        if (isVersionConflict(command.failure!))
          TextButton(onPressed: reload, child: const Text('Tải phiên bản mới nhất')),
      ],
    ],
  );
}
