import '../../../../core/error/app_failure.dart';
import '../../domain/assistant_models.dart';

enum AssistantPhase { idle, creating, answering, resetting }

const _keep = Object();

class AssistantState {
  const AssistantState({
    this.messages = const [],
    this.phase = AssistantPhase.idle,
    this.failure,
    this.completed = 0,
    this.resetCount = 0,
    this.disclaimer = '',
    this.policyFailure,
    this.allowanceFailure,
    this.checkingAccess = true,
    this.allowance,
    this.lastSubmittedText,
    this.uncertain = false,
  });
  final List<AssistantMessage> messages;
  final AssistantPhase phase;
  final AppFailure? failure, policyFailure, allowanceFailure;
  final String disclaimer;
  final String? lastSubmittedText;
  final int completed, resetCount;
  final bool checkingAccess, uncertain;
  final AssistantAllowance? allowance;
  bool get busy => phase != AssistantPhase.idle;
  String? get pendingQuestion =>
      phase == AssistantPhase.creating || phase == AssistantPhase.answering
      ? lastSubmittedText
      : null;
  String? get retryText => messages.isNotEmpty && messages.last.delivery == AssistantDelivery.failed
      ? messages.last.text
      : null;
  bool canSend(String text) =>
      !busy &&
      !checkingAccess &&
      policyFailure == null &&
      allowanceFailure == null &&
      allowance != null &&
      allowance!.included &&
      text.trim().isNotEmpty &&
      text.trim().length <= allowance!.maximumChars &&
      (allowance!.remaining > 0 || (uncertain && retryText == text.trim()));

  AssistantState copy({
    List<AssistantMessage>? messages,
    AssistantPhase? phase,
    Object? failure = _keep,
    Object? policyFailure = _keep,
    Object? allowanceFailure = _keep,
    int? completed,
    int? resetCount,
    String? disclaimer,
    bool? checkingAccess,
    AssistantAllowance? allowance,
    String? lastSubmittedText,
    bool? uncertain,
  }) => AssistantState(
    messages: messages ?? this.messages,
    phase: phase ?? this.phase,
    failure: identical(failure, _keep) ? this.failure : failure as AppFailure?,
    policyFailure: identical(policyFailure, _keep)
        ? this.policyFailure
        : policyFailure as AppFailure?,
    allowanceFailure: identical(allowanceFailure, _keep)
        ? this.allowanceFailure
        : allowanceFailure as AppFailure?,
    completed: completed ?? this.completed,
    resetCount: resetCount ?? this.resetCount,
    disclaimer: disclaimer ?? this.disclaimer,
    checkingAccess: checkingAccess ?? this.checkingAccess,
    allowance: allowance ?? this.allowance,
    lastSubmittedText: lastSubmittedText ?? this.lastSubmittedText,
    uncertain: uncertain ?? this.uncertain,
  );
}
