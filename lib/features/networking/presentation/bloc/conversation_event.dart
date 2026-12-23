part of 'conversation_bloc.dart';

sealed class ConversationEvent {
  const ConversationEvent();
}

final class ConversationLoadRequested extends ConversationEvent {
  const ConversationLoadRequested();
}

final class ConversationOpenRequested extends ConversationEvent {
  const ConversationOpenRequested();
}

/// Looks, without showing anything, whether the partner has started the conversation.
final class ConversationStartCheckRequested extends ConversationEvent {
  const ConversationStartCheckRequested();
}

final class ConversationRefreshMessagesRequested extends ConversationEvent {
  const ConversationRefreshMessagesRequested();
}

final class ConversationLoadOlderRequested extends ConversationEvent with Reply<void> {
  ConversationLoadOlderRequested();
}

final class ConversationClearHistoryRequested extends ConversationEvent with Reply<bool> {
  ConversationClearHistoryRequested();
}

final class ConversationSendRequested extends ConversationEvent with Reply<bool> {
  ConversationSendRequested(this.text, {this.files = const []});
  final String text;
  final List<ChatDraftFile> files;
}
