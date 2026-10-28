import 'dart:typed_data';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../company/data/company_repository.dart';

const associationDirectoryApi = '/platform-tenant/api/associations';

class MembershipRepository {
  const MembershipRepository(this.api);
  final ApiClient api;
  Future<Json> associationAvailability(String tenantId) async => jsonObject(
    await api.get(
      '$associationDirectoryApi/${Uri.encodeComponent(tenantId)}/availability',
      authenticated: true,
    ),
  );
  Future<List<Json>> allowanceFields() async =>
      jsonRows(await api.get('$companyApi/membership-allowance-fields', authenticated: true));
  Future<Json> allowanceUsage(String companyId, String tenantId) async => jsonObject(
    await api.get(
      '${company(companyId)}/tenants/${Uri.encodeComponent(tenantId)}/membership-allowances',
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

  /// The company's own join applications to every association, newest first.
  Future<ResultPage> applications(String companyId, int page) async {
    final result = ResultPage.fromJson(
      await api.get(
        '${company(companyId)}/membership-applications',
        query: {'page': page, 'pageSize': 20},
        authenticated: true,
      ),
    );
    final names = <String, Future<String?>>{};
    final items = await Future.wait(result.items.map((item) => _displayNames(item, names: names)));
    return ResultPage(items, result.page, result.total);
  }

  Future<List<Json>> relationships(String companyId) async => jsonRows(
    await api.get('${company(companyId)}/association-relationships', authenticated: true),
  );
  Future<List<Json>> history(String companyId, String id) async =>
      jsonRows(await api.get('${member(companyId, id)}/history', authenticated: true));
  Future<Json> membership(String companyId, String id) async =>
      _displayNames(jsonObject(await api.get(member(companyId, id), authenticated: true)));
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
  Future<void> reconcilePackage(String companyId, String id, String subscriptionId) async =>
      api.post(
        '${member(companyId, id)}/package-subscriptions/$subscriptionId/reconcile',
        authenticated: true,
        replayOnUnauthorized: false,
      );
  Future<void> cancelPackage(String companyId, String id, String subscriptionId) async => api.post(
    '${member(companyId, id)}/package-subscriptions/${Uri.encodeComponent(subscriptionId)}/cancel',
    authenticated: true,
    replayOnUnauthorized: false,
  );
  Future<Json> renewalPreview(String companyId, String id) async => jsonObject(
    await api.get(
      '${member(companyId, id)}/package-subscriptions/renewal-preview',
      authenticated: true,
    ),
  );
  Future<Json> activatePackageNow(String companyId, String id, String subscriptionId) async =>
      jsonObject(
        await api.post(
          '${member(companyId, id)}/package-subscriptions/$subscriptionId/activate-now',
          body: {'acceptRemainingTimeLoss': true},
          authenticated: true,
          replayOnUnauthorized: false,
        ),
      );
  Future<Json> purchasePackage(
    String companyId,
    String id,
    Json input, {
    String operation = 'purchase',
  }) async => jsonObject(
    await api.post(
      '${member(companyId, id)}/package-subscriptions${operation == 'renew'
          ? '/renew'
          : operation == 'change'
          ? '/change-plan'
          : ''}',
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

  /// With [cancelPendingPurchase] the pending purchase is cancelled first, unless money was collected.
  Future<void> leave(
    String companyId,
    String id,
    int version, {
    bool cancelPendingPurchase = false,
  }) async => api.post(
    '${member(companyId, id)}/leave',
    body: {'version': version, if (cancelPendingPurchase) 'cancelPendingPurchase': true},
    authenticated: true,
    replayOnUnauthorized: false,
  );
}
