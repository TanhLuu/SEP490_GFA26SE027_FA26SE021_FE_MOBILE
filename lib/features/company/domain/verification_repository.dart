import 'dart:typed_data';
import 'verification_case_view.dart';
import 'company_documents.dart';
import 'company_profile_change.dart';

abstract interface class VerificationRepository {
  Future<List<VerificationCaseView>> caseViews(String companyId);
  Future<List<CompanyProfileChange>> changes(String companyId);

  /// Every document type shown to companies with its approved version and progress.
  Future<CompanyDocuments> documents(String companyId);

  /// Opens the owner's own case of optional documents with its first file; answers the id of that case.
  Future<String> startSelfSubmission(
    String companyId,
    String documentType,
    String fileName,
    Uint8List bytes,
  );
  Future<Uint8List> approvedFile(String companyId, CompanyDocumentFile file);
  Future<void> createChangeRequest(String companyId, Map<String, Object?> values);
  Future<void> updateChangeRequest(
    String companyId,
    String caseId,
    Map<String, Object?> values,
    int version,
  );
  Future<void> submit(String companyId, String caseId, int version);
  Future<void> cancel(String companyId, String caseId, int version);
  Future<void> upload(
    String companyId,
    String caseId,
    int version,
    String documentType,
    String fileName,
    Uint8List bytes,
  );
  Future<void> deleteDocument(String companyId, String caseId, String documentId, int version);
  Future<Uint8List> document(String companyId, String caseId, String documentId);
}
