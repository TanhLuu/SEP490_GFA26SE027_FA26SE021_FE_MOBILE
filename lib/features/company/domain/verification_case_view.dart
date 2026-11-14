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
  });
  final VerificationCase record;
  final List<CompanyDocument> documents;
  final List<DocumentRequirement> uploadableDocuments, requestedDocuments;
  final List<RegistrationHistoryEntry> history;
  final bool overdue;
}
