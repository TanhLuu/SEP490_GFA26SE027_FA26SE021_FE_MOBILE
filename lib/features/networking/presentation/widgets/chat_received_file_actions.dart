part of 'chat_attachments.dart';

/// Size and download button of a received chat file.
class _ChatReceivedFileActions extends StatelessWidget {
  const _ChatReceivedFileActions({
    required this.file,
    required this.foreground,
    required this.busy,
    required this.download,
  });

  final ChatAttachment file;
  final Color foreground;
  final bool busy;
  final Future<void> Function() download;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          chatFileSize(file.size),
          style: AppTypography.caption.copyWith(color: foreground.withValues(alpha: .75)),
        ),
        const SizedBox(width: 8),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: foreground),
          onPressed: busy ? null : download,
          child: Text(busy ? 'Đang tải…' : 'Tải xuống'),
        ),
      ],
    );
  }
}

/// Icon and name of a received (non-image) file.
class _ReceivedFileName extends StatelessWidget {
  const _ReceivedFileName({required this.name, required this.color});
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.description_outlined, color: color),
      const SizedBox(width: 8),
      Flexible(
        child: Text(name, style: AppTypography.bodyMedium.copyWith(color: color)),
      ),
    ],
  );
}
