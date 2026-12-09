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
    this.submissions = 0,
    this.resetCount = 0,
    this.disclaimer = '',
    this.policyFailure,
    this.allowanceFailure,
    this.checkingAccess = true,
    this.allowance,
    this.lastSubmittedText,
    this.uncertain = false,
    this.readingProgress,
    this.documents = const [],
    this.documentsReady = false,
    this.documentsFailure,
    this.selectedDocumentIds,
  });
  final List<AssistantMessage> messages;
  final AssistantPhase phase;
  final List<AssistantDocument> documents;
  final bool documentsReady;
  final AppFailure? documentsFailure;
  final List<String>? selectedDocumentIds;
  bool get documentSelectionUsable =>
      documentsReady &&
      documentsFailure == null &&
      documents.isNotEmpty &&
      (selectedDocumentIds == null ||
          (selectedDocumentIds!.isNotEmpty &&
              selectedDocumentIds!.every((id) => documents.any((d) => d.id == id))));
  final AssistantReadingProgress? readingProgress;
  final AppFailure? failure, policyFailure, allowanceFailure;
  final String disclaimer;
  final String? lastSubmittedText;
  final int completed, resetCount, submissions;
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
      documentSelectionUsable &&
      policyFailure == null &&
      allowanceFailure == null &&
      allowance != null &&
      allowance!.included &&
      allowance!.maximumChars != null &&
      allowance!.maximumChars! > 0 &&
      text.trim().isNotEmpty &&
      text.trim().length <= allowance!.maximumChars! &&
      (allowance!.remaining > 0 || (uncertain && retryText == text.trim()));

  AssistantState copy({
    List<AssistantMessage>? messages,
    AssistantPhase? phase,
    Object? failure = _keep,
    Object? policyFailure = _keep,
    Object? allowanceFailure = _keep,
    int? completed,
    int? submissions,
    int? resetCount,
    String? disclaimer,
    bool? checkingAccess,
    AssistantAllowance? allowance,
    Object? lastSubmittedText = _keep,
    bool? uncertain,
    Object? readingProgress = _keep,
    List<AssistantDocument>? documents,
    bool? documentsReady,
    Object? documentsFailure = _keep,
    Object? selectedDocumentIds = _keep,
  }) => AssistantState(
    documents: documents ?? this.documents,
    documentsReady: documentsReady ?? this.documentsReady,
    documentsFailure: identical(documentsFailure, _keep)
        ? this.documentsFailure
        : documentsFailure as AppFailure?,
    selectedDocumentIds: identical(selectedDocumentIds, _keep)
        ? this.selectedDocumentIds
        : selectedDocumentIds as List<String>?,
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
    submissions: submissions ?? this.submissions,
    resetCount: resetCount ?? this.resetCount,
    disclaimer: disclaimer ?? this.disclaimer,
    checkingAccess: checkingAccess ?? this.checkingAccess,
    allowance: allowance ?? this.allowance,
    lastSubmittedText: identical(lastSubmittedText, _keep)
        ? this.lastSubmittedText
        : lastSubmittedText as String?,
    uncertain: uncertain ?? this.uncertain,
    readingProgress: identical(readingProgress, _keep)
        ? this.readingProgress
        : readingProgress as AssistantReadingProgress?,
  );
}
