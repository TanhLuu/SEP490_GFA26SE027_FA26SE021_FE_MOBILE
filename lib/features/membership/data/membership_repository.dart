import '../domain/membership_repository.dart';
export '../domain/membership_repository.dart';
import 'package_mapping.dart';

import 'membership_record_mapping.dart';
import 'membership_resource_mapping.dart';

import 'dart:typed_data';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../company/data/company_repository.dart';
part 'membership_package_requests.dart';
part 'membership_directory_requests.dart';

const associationDirectoryApi = '/platform-tenant/api/associations';

class ApiMembershipRepository implements MembershipRepository {
  const ApiMembershipRepository(this.api);
  final ApiClient api;

  Future<Json> associationAvailability(String tenantId) async => jsonObject(
    await api.get(
      '$associationDirectoryApi/${Uri.encodeComponent(tenantId)}/availability',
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

  @override
  Future<void> reconcilePackage(String companyId, String id, String subscriptionId) async =>
      api.post(
        '${member(companyId, id)}/package-subscriptions/$subscriptionId/reconcile',
        authenticated: true,
        replayOnUnauthorized: false,
      );
  @override
  Future<void> cancelPackage(String companyId, String id, String subscriptionId) async => api.post(
    '${member(companyId, id)}/package-subscriptions/${Uri.encodeComponent(subscriptionId)}/cancel',
    authenticated: true,
    replayOnUnauthorized: false,
  );

  Future<Json> application(String id) async {
    final view = jsonObject(await api.get(applicationPath(id), authenticated: true));
    return {...view, 'application': await _displayNames(jsonObject(view['application']))};
  }

  @override
  Future<Uint8List> downloadDocument(String id, String documentId) =>
      api.download('${applicationPath(id)}/approved-business-documents/$documentId/download');
  @override
  Future<void> submit(String id, int version) async => api.post(
    '${applicationPath(id)}/submit',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  @override
  Future<void> withdrawApplication(String id, int version) async => api.post(
    '${applicationPath(id)}/withdraw',
    body: {'version': version},
    authenticated: true,
    replayOnUnauthorized: false,
  );

  @override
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

  @override
  Future<AssociationProfile> readAssociationProfile(String tenant) async =>
      associationProfileFromJson(await associationProfile(tenant));
  @override
  Future<AssociationAvailability> readAssociationAvailability(String tenant) async =>
      associationAvailabilityFromJson(await associationAvailability(tenant));
  @override
  Future<List<MembershipHistoryEntry>> membershipHistory(String company, String member) async =>
      (await history(company, member)).map(membershipHistoryFromJson).toList();
  @override
  Future<List<AllowanceField>> allowanceDefinitions() async =>
      (await allowanceFields()).map(allowanceFieldFromJson).toList();
  @override
  Future<List<AllowanceUsage>> membershipUsage(String company, String tenant) async => jsonRows(
    (await allowanceUsage(company, tenant))['allowances'],
  ).map(allowanceUsageFromJson).toList();
  @override
  Future<MembershipResultPage<AssociationSummary>> associationDirectory(
    String? company,
    String term,
    int page,
  ) async {
    final relations = company == null ? const <Json>[] : await relationships(company);
    final result = await associations(term, page: page);
    return MembershipResultPage(
      result.items.map((item) {
        final relation = relations.where((r) => r['tenantId'] == item['tenantId']).firstOrNull;
        return associationSummaryFromJson(item, relationship: relation);
      }).toList(),
      result.page,
      result.total,
    );
  }

  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String company,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) async {
    final result = await (applications
        ? this.applications(company, page)
        : invitations
        ? this.invitations(company, page)
        : memberships(company, page));
    return MembershipResultPage(
      result.items.map(membershipRecordFromJson).toList(),
      result.page,
      result.total,
    );
  }

  @override
  Future<MembershipRecord> readMembership(String company, String member) async =>
      membershipRecordFromJson(await membership(company, member));
  @override
  Future<MembershipApplicationView> readApplication(String id) async =>
      applicationViewFromJson(await application(id));
  @override
  Future<MembershipApplicationView> startApplication(String company, String tenant) async =>
      applicationViewFromJson(await createApplication(company, tenant));
  @override
  Future<String?> answerInvitation(String company, String id, bool accept) async {
    final result = await respondInvitation(company, id, accept);
    return accept
        ? textOf(jsonObject(jsonObject(result['application'])['application']), 'applicationId')
        : null;
  }

  @override
  Future<MembershipOptions> packageOptions(String company, String tenant) async =>
      membershipOptionsFromJson(await options(company, tenant));
  @override
  Future<List<PackageSubscriptionView>> subscriptions(String company, String member) async =>
      (await packageSubscriptions(company, member)).map(packageSubscriptionViewFromJson).toList();
  @override
  Future<PackageRenewalQuote> previewRenewal(String company, String member) async =>
      packageRenewalQuoteFromJson(await renewalPreview(company, member));
  @override
  Future<PackagePurchaseResult> buyPackage(
    String company,
    String member,
    PackagePurchaseRequest request,
  ) async => packagePurchaseResultFromJson(
    await purchasePackage(
      company,
      member,
      packagePurchaseBody(request),
      operation: request.operation,
    ),
  );
  @override
  Future<PackagePurchaseResult> retryInvoice(
    String company,
    String member,
    String subscription,
  ) async =>
      packagePurchaseResultFromJson(await retryPackageInvoice(company, member, subscription));
  @override
  Future<AssociationIdentity> associationIdentity(String tenant) async =>
      associationIdentityFromJson(await associationColors(tenant));

  @override
  Future<Uint8List> associationLogo(String subdomain) => api.download(
    '/platform-tenant/api/public/tenant-sites/${Uri.encodeComponent(subdomain)}/logo',
  );
}
