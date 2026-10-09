import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../company/data/company_repository.dart';

const associationDirectoryApi = '/platform-tenant/api/associations';

class MembershipRepository {
  const MembershipRepository(this.api);
  final ApiClient api;
  String company(String id) => '$companyApi/companies/$id';
  String member(String companyId, String id) => '${company(companyId)}/memberships/$id';
  String applicationPath(String id) => '$companyApi/membership-applications/$id';

  Future<ResultPage> memberships(String companyId, int page) async => ResultPage.fromJson(
    await api.get(
      '${company(companyId)}/memberships',
      query: {'page': page, 'pageSize': 20},
      authenticated: true,
    ),
  );
  Future<Json> membership(String companyId, String id) async =>
      jsonObject(await api.get(member(companyId, id), authenticated: true));
  Future<List<Json>> contacts(String companyId, String id) async =>
      jsonRows(await api.get('${member(companyId, id)}/contacts', authenticated: true));
  Future<ResultPage> invitations(String companyId, int page) async => ResultPage.fromJson(
    await api.get(
      '${company(companyId)}/membership-invitations',
      query: {'page': page, 'pageSize': 20},
      authenticated: true,
    ),
  );
  Future<Json> respondInvitation(String companyId, String id, bool accept) async => jsonObject(
    await api.post(
      '${company(companyId)}/membership-invitations/$id/${accept ? 'accept' : 'decline'}',
      body: {},
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );

  /// ACTIVE associations open to membership discovery (Platform directory; public display data only).
  Future<ResultPage> associations(String search, {int page = 1}) async {
    final row = jsonObject(
      await api.get(
        associationDirectoryApi,
        query: {'search': search.isEmpty ? null : search, 'page': page, 'pageSize': 20},
        authenticated: true,
      ),
    );
    // Platform uses totalCount; Company membership lists use total.
    return ResultPage(jsonRows(row['items']), row['page'] as int, row['totalCount'] as int);
  }

  Future<Json> options(String companyId, String tenantId) async => jsonObject(
    await api.get(
      '${company(companyId)}/associations/$tenantId/membership-options',
      authenticated: true,
    ),
  );
  Future<Json> createApplication(String companyId, String tenantId, String? tierId) async =>
      jsonObject(
        await api.post(
          '${company(companyId)}/membership-applications',
          body: {'tenantId': tenantId, 'requestedTierId': tierId},
          authenticated: true,
          replayOnUnauthorized: false,
        ),
      );
  Future<Json> application(String id) async =>
      jsonObject(await api.get(applicationPath(id), authenticated: true));
  Future<void> updateApplication(String id, String? tierId, int version) async => api.put(
    applicationPath(id),
    body: {'requestedTierId': tierId, 'version': version},
    authenticated: true,
  );
  Future<void> respondRequirement(
    String id,
    String requirementId,
    String? response,
    int version,
  ) async => api.put(
    '${applicationPath(id)}/requirements/$requirementId/response',
    body: {'responseText': response, 'version': version},
    authenticated: true,
  );
  Future<void> saveDocument(
    String id,
    String? documentId,
    Json fields,
    int version,
    Uint8List bytes,
    String fileName,
    String contentType,
  ) async {
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw ArgumentError('Document size must be 1 byte to 10 MB');
    }
    if (!const ['application/pdf', 'image/png', 'image/jpeg'].contains(contentType)) {
      throw ArgumentError('Unsupported document type');
    }
    final form = FormData.fromMap({
      'version': version.toString(),
      'documentType': fields['documentType'],
      if (fields['applicationRequirementId'] != null && fields['applicationRequirementId'] != '')
        'applicationRequirementId': fields['applicationRequirementId'],
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType.parse(contentType),
      ),
    });
    await api.upload(
      '${applicationPath(id)}/documents${documentId == null ? '' : '/$documentId'}/upload',
      form,
      replace: documentId != null,
    );
  }

  Future<Uint8List> downloadDocument(String id, String documentId) =>
      api.download('${applicationPath(id)}/documents/$documentId/download');

  Future<void> respondInformation(
    String id,
    String requestId,
    String response,
    int version,
  ) async => api.post(
    '${applicationPath(id)}/information-requests/$requestId/respond',
    body: {'responseMessage': response, 'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  Future<void> submit(String id, int version, bool resubmit) async => api.post(
    '${applicationPath(id)}/${resubmit ? 'resubmit' : 'submit'}',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  Future<ResultPage> changes(String companyId, String id, int page) async => ResultPage.fromJson(
    await api.get(
      '${member(companyId, id)}/change-requests',
      query: {'page': page, 'pageSize': 20},
      authenticated: true,
    ),
  );
  Future<void> createChange(String companyId, String id, Json fields, int version) async =>
      api.post(
        '${member(companyId, id)}/change-requests',
        body: {...fields, 'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );
  Future<void> cancelChange(String companyId, String id, String requestId, int version) async =>
      api.post(
        '${member(companyId, id)}/change-requests/$requestId/cancel',
        body: {'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );
  Future<ResultPage> offers(String companyId, String id, int page) async => ResultPage.fromJson(
    await api.get(
      '${member(companyId, id)}/offers',
      query: {'page': page, 'pageSize': 20},
      authenticated: true,
    ),
  );
  Future<void> saveOffer(
    String companyId,
    String id,
    String? offerId,
    Json fields,
    int version,
  ) async {
    final path = '${member(companyId, id)}/offers${offerId == null ? '' : '/$offerId'}';
    if (offerId == null) {
      await api.post(
        path,
        body: {...fields, 'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );
    } else {
      await api.put(path, body: {...fields, 'version': version}, authenticated: true);
    }
  }

  Future<void> transitionOffer(
    String companyId,
    String id,
    String offerId,
    String action,
    int version,
  ) async => api.post(
    '${member(companyId, id)}/offers/$offerId/$action',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
}
