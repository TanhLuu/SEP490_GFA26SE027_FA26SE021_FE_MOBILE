import '../domain/verification_repository.dart';
export '../domain/verification_repository.dart';
import '../domain/verification_case_view.dart';
import '../domain/company_documents.dart';
import '../domain/company_profile_change.dart';
import 'verification_mapping.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import 'business_registration_repository.dart';
import 'company_repository.dart';

/// Verification cases of the owner's company: change requests the platform approves before any
/// verified value changes, and the platform's requests for documents again (reverification).
class ApiVerificationRepository implements VerificationRepository {
  const ApiVerificationRepository(this.api);
  final ApiClient api;

  String _company(String companyId) => '$companyApi/companies/${Uri.encodeComponent(companyId)}';
  String _case(String companyId, String caseId) =>
      '${_company(companyId)}/verification-cases/${Uri.encodeComponent(caseId)}';

  /// Newest first; each item is a case view (`case`, `documents`, `history`, ...).
  Future<List<Json>> cases(String companyId) async =>
      jsonRows(await api.get('${_company(companyId)}/verification-cases', authenticated: true));

  @override
  /// Only the values that change are sent, with the owner's reason.
  Future<Json> createChangeRequest(String companyId, Json values) async => jsonObject(
    await api.post(
      '${_company(companyId)}/change-requests',
      body: values,
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );

  @override
  Future<void> updateChangeRequest(String companyId, String caseId, Json values, int version) =>
      api.put(
        '${_company(companyId)}/change-requests/${Uri.encodeComponent(caseId)}',
        body: {...values, 'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );

  @override
  Future<void> submit(String companyId, String caseId, int version) => api.post(
    '${_case(companyId, caseId)}/submit',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );

  @override
  Future<void> cancel(String companyId, String caseId, int version) => api.post(
    '${_case(companyId, caseId)}/cancel',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );

  @override
  Future<void> upload(
    String companyId,
    String caseId,
    int version,
    String documentType,
    String fileName,
    Uint8List bytes,
  ) async {
    await api.upload(
      '${_case(companyId, caseId)}/documents/upload',
      _form(documentType, fileName, bytes, version: version),
    );
  }

  FormData _form(String documentType, String fileName, Uint8List bytes, {int? version}) {
    final invalid = RegistrationDocumentPolicy.validate(fileName, bytes.length);
    if (invalid.isNotEmpty) {
      throw AppFailure(FailureCategory.validation, code: invalid, statusCode: 400);
    }
    return FormData.fromMap({
      if (version != null) 'version': version.toString(),
      'documentType': documentType,
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType.parse(
          RegistrationDocumentPolicy.types[fileName.split('.').last.toLowerCase()]!,
        ),
      ),
    });
  }

  @override
  Future<CompanyDocuments> documents(String companyId) async => companyDocumentsFromJson(
    jsonObject(await api.get('${_company(companyId)}/documents', authenticated: true)),
  );

  @override
  Future<String> startSelfSubmission(
    String companyId,
    String documentType,
    String fileName,
    Uint8List bytes,
  ) async => textOf(
    jsonObject(
      await api.upload(
        '${_company(companyId)}/documents/upload',
        _form(documentType, fileName, bytes),
      ),
    ),
    'caseId',
  );

  @override
  Future<Uint8List> approvedFile(String companyId, CompanyDocumentFile file) =>
      file.caseId.isNotEmpty
      ? document(companyId, file.caseId, file.documentId)
      : api.download(
          '$companyApi/business-registrations/${Uri.encodeComponent(file.registrationId)}/documents/${Uri.encodeComponent(file.documentId)}/download',
        );

  @override
  Future<void> deleteDocument(String companyId, String caseId, String documentId, int version) =>
      api.delete(
        '${_case(companyId, caseId)}/documents/${Uri.encodeComponent(documentId)}',
        body: {'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );

  @override
  /// Owner-only preview bytes, using the same verified document boundary as Web.
  Future<Uint8List> document(String companyId, String caseId, String documentId) =>
      api.download('${_case(companyId, caseId)}/documents/${Uri.encodeComponent(documentId)}/view');

  /// Append-only record of changed profile values (newest first).
  Future<List<Json>> profileChanges(String companyId) async =>
      jsonRows(await api.get('${_company(companyId)}/profile-changes', authenticated: true));

  @override
  Future<List<VerificationCaseView>> caseViews(String company) async =>
      (await cases(company)).map(verificationViewFromJson).toList();
  @override
  Future<List<CompanyProfileChange>> changes(String company) async =>
      (await profileChanges(company)).map(profileChangeFromJson).toList();
}
