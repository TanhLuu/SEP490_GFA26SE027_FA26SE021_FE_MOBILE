import '../domain/registration_document_policy.dart';
export '../domain/registration_document_policy.dart';
import '../domain/business_registration_repository.dart';
export '../domain/business_registration_repository.dart';
import 'registration_mapping.dart';
import '../domain/registration_view.dart';
import '../domain/company_document.dart';
import '../domain/registration_history_entry.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import 'company_repository.dart';

class ApiBusinessRegistrationRepository implements BusinessRegistrationRepository {
  const ApiBusinessRegistrationRepository(this.api);
  final ApiClient api;
  static const path = '$companyApi/business-registrations';
  String detailPath(String id) => '$path/${Uri.encodeComponent(id)}';
  Future<Json> mine(int page) async => jsonObject(
    await api.get('$path/mine', query: {'page': page, 'pageSize': 20}, authenticated: true),
  );
  Future<Json> detail(String id) async =>
      jsonObject(await api.get(detailPath(id), authenticated: true));
  Future<List<Json>> documents(String id) async =>
      jsonRows(await api.get('${detailPath(id)}/documents', authenticated: true));
  Future<List<Json>> history(String id) async =>
      jsonRows(await api.get('${detailPath(id)}/history', authenticated: true));
  Future<Json> create(Json fields) async => jsonObject(
    await api.post(path, body: fields, authenticated: true, replayOnUnauthorized: false),
  );
  @override
  Future<void> save(String id, Json fields, int version, int companyVersion) => api.put(
    detailPath(id),
    body: {...fields, 'version': version, 'companyVersion': companyVersion},
    authenticated: true,
  );
  @override
  Future<void> submit(String id, int version, {required bool resubmit}) => api.post(
    '${detailPath(id)}/${resubmit ? 'resubmit' : 'submit'}',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  @override
  Future<void> cancel(String id, int version) => api.post(
    '${detailPath(id)}/cancel',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  @override
  Future<void> upload(
    String id,
    int version,
    String documentType,
    String fileName,
    Uint8List bytes,
  ) async {
    final invalid = RegistrationDocumentPolicy.validate(fileName, bytes.length);
    if (invalid.isNotEmpty) {
      throw AppFailure(FailureCategory.validation, code: invalid, statusCode: 400);
    }
    final form = FormData.fromMap({
      'version': version.toString(),
      'documentType': documentType,
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType.parse(
          RegistrationDocumentPolicy.types[fileName.split('.').last.toLowerCase()]!,
        ),
      ),
    });
    await api.upload('${detailPath(id)}/documents/upload', form);
  }

  @override
  Future<void> deleteDocument(String id, String documentId, int version) async {
    await api.delete(
      '${detailPath(id)}/documents/${Uri.encodeComponent(documentId)}',
      body: {'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  @override
  Future<Uint8List> download(String id, String documentId) =>
      api.download('${detailPath(id)}/documents/${Uri.encodeComponent(documentId)}/download');

  @override
  Future<RegistrationPage> minePage(int page) async => registrationPageFromJson(await mine(page));
  @override
  Future<RegistrationView> detailView(String id) async =>
      registrationViewFromJson(await detail(id));
  @override
  Future<List<CompanyDocument>> documentRecords(String id) async =>
      (await documents(id)).map(companyDocumentFromJson).toList();
  @override
  Future<List<RegistrationHistoryEntry>> historyEntries(String id) async =>
      (await history(id)).map(registrationHistoryFromJson).toList();
  @override
  Future<RegistrationView> createView(Json fields) async =>
      registrationViewFromJson(await create(fields));
}
