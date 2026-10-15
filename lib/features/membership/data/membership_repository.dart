import 'dart:typed_data';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../company/data/company_repository.dart';

const associationDirectoryApi = '/platform-tenant/api/associations';

class MembershipRepository {
  const MembershipRepository(this.api);
  final ApiClient api;
  Future<List<Json>> benefitDefinitions() async =>
      jsonRows(await api.get('$companyApi/membership-benefit-definitions', authenticated: true));
  Future<Json> benefitUsage(String companyId, String tenantId) async => jsonObject(
    await api.get(
      '${company(companyId)}/tenants/${Uri.encodeComponent(tenantId)}/membership-benefits',
      authenticated: true,
    ),
  );
  String company(String id) => '$companyApi/companies/$id';
  String member(String companyId, String id) => '${company(companyId)}/memberships/$id';
  String applicationPath(String id) => '$companyApi/membership-applications/$id';

  Future<Json> _displayNames(Json record, {Map<String, Future<String?>>? names}) async {
    final tenantId = textOf(record, 'tenantId');
    String? tenantName;
    if (tenantId.isNotEmpty) {
      Future<String?> lookup() async {
        try {
          final identity = jsonObject(
            await api.get('$associationDirectoryApi/$tenantId/colors', authenticated: true),
          );
          final value = textOf(identity, 'displayName');
          return value.isEmpty ? null : value;
        } catch (_) {
          // Missing/inaccessible public identity must not hide a valid membership.
          return null;
        }
      }

      tenantName = await (names?.putIfAbsent(tenantId, lookup) ?? lookup());
    }
    return {...record, 'tenantName': tenantName ?? 'Chưa có tên hiệp hội'};
  }

  Future<ResultPage> memberships(String companyId, int page) async {
    final result = ResultPage.fromJson(
      await api.get(
        '${company(companyId)}/memberships',
        query: {'page': page, 'pageSize': 20},
        authenticated: true,
      ),
    );
    final names = <String, Future<String?>>{};
    final items = await Future.wait(result.items.map((item) => _displayNames(item, names: names)));
    return ResultPage(items, result.page, result.total);
  }

  Future<Json> membership(String companyId, String id) async =>
      _displayNames(jsonObject(await api.get(member(companyId, id), authenticated: true)));
  Future<List<Json>> contacts(String companyId, String id) async =>
      jsonRows(await api.get('${member(companyId, id)}/contacts', authenticated: true));
  Future<ResultPage> invitations(String companyId, int page) async {
    final result = ResultPage.fromJson(
      await api.get(
        '${company(companyId)}/membership-invitations',
        query: {'page': page, 'pageSize': 20},
        authenticated: true,
      ),
    );
    final names = <String, Future<String?>>{};
    final items = await Future.wait(
      result.items.map(
        (item) async => {
          ...item,
          'invitation': await _displayNames({
            ...jsonObject(item['invitation']),
            'companyName': item['companyName'],
            'proposedPackageName': item['proposedPackageName'],
          }, names: names),
        },
      ),
    );
    return ResultPage(items, result.page, result.total);
  }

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
  Future<Json> createApplication(String companyId, String tenantId) async => jsonObject(
    await api.post(
      '${company(companyId)}/membership-applications',
      body: {'tenantId': tenantId},
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
  Future<List<Json>> packageSubscriptions(String companyId, String id) async => jsonRows(
    await api.get('${member(companyId, id)}/package-subscriptions', authenticated: true),
  );
  Future<Json> purchasePackage(String companyId, String id, Json input) async => jsonObject(
    await api.post(
      '${member(companyId, id)}/package-subscriptions',
      body: input,
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
  Future<Json> retryPackageInvoice(String companyId, String id, String subscriptionId) async =>
      jsonObject(
        await api.post(
          '${member(companyId, id)}/package-subscriptions/$subscriptionId/billing-invoice/retry',
          body: {},
          authenticated: true,
          replayOnUnauthorized: false,
        ),
      );
  Future<Json> application(String id) async {
    final view = jsonObject(await api.get(applicationPath(id), authenticated: true));
    return {...view, 'application': await _displayNames(jsonObject(view['application']))};
  }

  Future<Uint8List> downloadDocument(String id, String documentId) =>
      api.download('${applicationPath(id)}/approved-business-documents/$documentId/download');
  Future<void> submit(String id, int version) async => api.post(
    '${applicationPath(id)}/submit',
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
