import 'networking_models_helpers.dart';

final class Conversation {
  const Conversation(this.conversationId, this.status);
  factory Conversation.fromJson(Map<String, dynamic> row) => Conversation(
    networkingString(row, 'conversationId'),
    networkingOptional(row, 'status') ?? 'ACTIVE',
  );
  final String conversationId;
  final String status;
}
