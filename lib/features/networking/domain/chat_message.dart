import 'networking_models_helpers.dart';
import 'chat_attachment.dart';

final class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.senderAccountId,
    this.senderName,
    required this.senderCompanyId,
    required this.content,
    this.attachments = const [],
    this.sentAt,
    this.readAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> row) {
    final receipt = row['ownReceipt'];
    return ChatMessage(
      messageId: networkingString(row, 'messageId'),
      senderAccountId: networkingString(row, 'senderAccountId'),
      senderName: networkingOptional(row, 'senderName'),
      senderCompanyId: networkingString(row, 'senderCompanyId'),
      content: networkingOptional(row, 'content') ?? '',
      attachments: row['attachments'] is List
          ? [
              for (final file in row['attachments'] as List)
                ChatAttachment.fromJson(networkingMap(file)),
            ]
          : const [],
      sentAt: networkingDate(row, 'sentAt'),
      readAt: receipt is Map ? networkingDate(networkingMap(receipt), 'readAt') : null,
    );
  }

  final String messageId;
  final String senderAccountId;
  final String? senderName;
  final String senderCompanyId;
  final String content;
  final List<ChatAttachment> attachments;
  final DateTime? sentAt;

  /// The signed-in account's own read receipt (the partner's read state is not disclosed).
  final DateTime? readAt;

  bool sentBy(String companyId) => networkingSame(senderCompanyId, companyId);
}
