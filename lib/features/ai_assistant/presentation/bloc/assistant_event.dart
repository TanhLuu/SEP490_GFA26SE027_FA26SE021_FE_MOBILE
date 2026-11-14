part of 'assistant_bloc.dart';

sealed class AssistantEvent {
  const AssistantEvent();
}

final class AssistantLoadPolicyRequested extends AssistantEvent with Reply<void> {
  AssistantLoadPolicyRequested();
}

final class AssistantSendRequested extends AssistantEvent {
  const AssistantSendRequested(this.input);
  final String input;
}

final class AssistantResetRequested extends AssistantEvent {
  const AssistantResetRequested();
}
