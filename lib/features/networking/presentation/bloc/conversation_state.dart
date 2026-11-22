part of 'conversation_bloc.dart';

final class ConversationState {
  const ConversationState({
    this.conversation,
    this.messages = const [],
    this.loading = true,
    this.sending = false,
    this.failure,
    this.actionFailure,
    this.hasMore = false,
    this.loadingOlder = false,
  });
  final Conversation? conversation;

  /// Oldest first, for display.
  final List<ChatMessage> messages;
  final bool hasMore, loadingOlder;
  final bool loading;
  final bool sending;
  final AppFailure? failure;
  final AppFailure? actionFailure;

  ConversationState copy({
    Conversation? conversation,
    List<ChatMessage>? messages,
    bool? loading,
    bool? sending,
    AppFailure? failure,
    AppFailure? actionFailure,
    bool? hasMore,
    bool? loadingOlder,
  }) => ConversationState(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    failure: failure,
    actionFailure: actionFailure,
    hasMore: hasMore ?? this.hasMore,
    loadingOlder: loadingOlder ?? this.loadingOlder,
  );
}
