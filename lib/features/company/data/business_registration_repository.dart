import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import 'company_repository.dart';

/// File policy defaults mirror the upload contract; builds may tighten them with --dart-define.
abstract final class RegistrationDocumentPolicy {
  static const maxBytes = int.fromEnvironment(
    'REGISTRATION_DOCUMENT_MAX_BYTES',
    defaultValue: 10485760,
  );
  static const types = {
    'pdf': 'application/pdf',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
  };
  static String validate(String name, int bytes) {
    if (!types.containsKey(name.split('.').last.toLowerCase())) {
      return 'REGISTRATION_DOCUMENT_TYPE_INVALID';
    }
    if (bytes <= 0 || bytes > maxBytes) return 'REGISTRATION_DOCUMENT_SIZE_INVALID';
    return '';
  }
}

class BusinessRegistrationRepository {
  const BusinessRegistrationRepository(this.api);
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
  Future<void> save(String id, Json fields, int version, int companyVersion) => api.put(
    detailPath(id),
    body: {...fields, 'version': version, 'companyVersion': companyVersion},
    authenticated: true,
  );
  Future<void> submit(String id, int version, {required bool resubmit}) => api.post(
    '${detailPath(id)}/${resubmit ? 'resubmit' : 'submit'}',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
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

  Future<void> deleteDocument(String id, String documentId, int version) async {
    await api.delete(
      '${detailPath(id)}/documents/${Uri.encodeComponent(documentId)}',
      body: {'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  Future<Uint8List> download(String id, String documentId) =>
      api.download('${detailPath(id)}/documents/${Uri.encodeComponent(documentId)}/download');
}
