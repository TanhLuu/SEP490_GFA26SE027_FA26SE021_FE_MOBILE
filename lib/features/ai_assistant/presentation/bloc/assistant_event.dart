part of 'assistant_bloc.dart';

sealed class AssistantEvent {
  const AssistantEvent();
}

final class AssistantLoadAccessRequested extends AssistantEvent with Reply<void> {
  AssistantLoadAccessRequested();
}

final class AssistantSendRequested extends AssistantEvent {
  const AssistantSendRequested(this.input);
  final String input;
}

final class AssistantResetRequested extends AssistantEvent {
  const AssistantResetRequested();
}

final class AssistantRetryRequested extends AssistantEvent {
  const AssistantRetryRequested();
}

final class AssistantBackgrounded extends AssistantEvent {
  const AssistantBackgrounded();
}

final class AssistantResumed extends AssistantEvent with Reply<void> {
  AssistantResumed();
}

final class AssistantProgressReceived extends AssistantEvent {
  const AssistantProgressReceived(this.request, this.progress);
  final RequestCancellation request;
  final AssistantReadingProgress progress;
}

final class AssistantDocumentsSelected extends AssistantEvent with Reply<bool> {
  AssistantDocumentsSelected(this.ids);
  final List<String>? ids;
}
