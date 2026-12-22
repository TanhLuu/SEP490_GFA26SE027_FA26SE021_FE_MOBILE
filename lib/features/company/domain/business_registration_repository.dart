import 'dart:typed_data';
import 'registration_view.dart';
import 'company_document.dart';
import 'registration_history_entry.dart';

abstract interface class BusinessRegistrationRepository {
  Future<RegistrationPage> minePage(int page);
  Future<RegistrationView> detailView(String id);
  Future<List<CompanyDocument>> documentRecords(String id);
  Future<List<RegistrationHistoryEntry>> historyEntries(String id);
  Future<RegistrationView> createView(Map<String, Object?> fields);
  Future<void> save(String id, Map<String, Object?> fields, int version, int companyVersion);
  Future<void> submit(String id, int version, {required bool resubmit});
  Future<void> cancel(String id, int version);
  Future<void> upload(
    String id,
    int version,
    String documentType,
    String fileName,
    Uint8List bytes,
  );
  Future<void> deleteDocument(String id, String documentId, int version);
  Future<Uint8List> download(String id, String documentId);
}
