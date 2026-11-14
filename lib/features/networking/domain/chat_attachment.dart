import 'networking_models_helpers.dart';

final class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.size,
  });
  factory ChatAttachment.fromJson(Map<String, dynamic> row) => ChatAttachment(
    id: networkingString(row, 'messageAttachmentId'),
    fileName: networkingString(row, 'fileName'),
    contentType: networkingString(row, 'contentType'),
    size: (row['fileSizeBytes'] as num?)?.toInt() ?? 0,
  );
  final String id;
  final String fileName;
  final String contentType;
  final int size;
  bool get image => contentType.startsWith('image/');
}
