import 'verification_case.dart';
import 'company_document.dart';
import 'document_requirement.dart';
import 'registration_history_entry.dart';

class VerificationCaseView {
  const VerificationCaseView({
    this.record = const VerificationCase(),
    this.documents = const [],
    this.uploadableDocuments = const [],
    this.requestedDocuments = const [],
    this.history = const [],
    this.overdue = false,
    this.selfSubmitted = false,
  });
  final VerificationCase record;
  final List<CompanyDocument> documents;
  final List<DocumentRequirement> uploadableDocuments, requestedDocuments;
  final List<RegistrationHistoryEntry> history;
  final bool overdue;

  /// The owner opened it to add optional documents: it never suspends, and the owner can cancel it until it is decided.
  final bool selfSubmitted;

  /// The platform waits for the owner's documents. The owner's own optional documents are not a request to answer, and
  /// an optional request past its deadline is closed by the platform: nothing is left to do.
  bool get asksOwner =>
      record.kind == 'REVERIFICATION' &&
      record.status == 'AWAITING_OWNER' &&
      !selfSubmitted &&
      (record.enforced || !overdue);

  /// The platform closed an unanswered request for optional documents at its deadline.
  bool get closedByDeadline {
    final due = DateTime.tryParse(record.dueAt ?? ''),
        decided = DateTime.tryParse(record.decidedAt ?? '');
    return record.status == 'CANCELLED' &&
        !record.enforced &&
        due != null &&
        decided != null &&
        !decided.isBefore(due);
  }

  /// What the platform added by itself to a request still waiting for the owner, since its last change of status:
  /// history lines that keep the same status. Shown beside the administrator's own message, never instead of it.
  List<String> get platformUpdates {
    if (record.status != 'AWAITING_OWNER') return const [];
    return history.reversed
        .takeWhile((entry) => entry.fromStatus == entry.toStatus)
        .map((entry) => entry.reason)
        .where((reason) => reason.isNotEmpty)
        .toList()
        .reversed
        .toList();
  }
}
