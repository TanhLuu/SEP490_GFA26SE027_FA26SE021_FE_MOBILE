part of 'membership_repository.dart';

extension _ApiMembershipRepositoryRequests on ApiMembershipRepository {
  Future<List<Json>> packageSubscriptions(String companyId, String id) async => jsonRows(
    await api.get('${member(companyId, id)}/package-subscriptions', authenticated: true),
  );

  Future<Json> renewalPreview(String companyId, String id) async => jsonObject(
    await api.get(
      '${member(companyId, id)}/package-subscriptions/renewal-preview',
      authenticated: true,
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
}
