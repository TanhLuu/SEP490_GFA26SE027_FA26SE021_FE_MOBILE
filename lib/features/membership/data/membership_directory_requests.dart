part of 'membership_repository.dart';

extension _MembershipDirectoryRequests on ApiMembershipRepository {
  /// The association's public branding colors (primary, secondary) and display name.
  Future<Json> associationColors(String tenantId) async => jsonObject(
    await api.get(
      '$associationDirectoryApi/${Uri.encodeComponent(tenantId)}/colors',
      authenticated: true,
    ),
  );

  /// What a member can read about an association: name and colors, then its public introduction
  /// and contacts (the association's public site); the second part is left out when unavailable.
  Future<Json> associationProfile(String tenantId) async {
    final identity = await associationColors(tenantId);
    final subdomain = textOf(identity, 'subdomain');
    if (subdomain.isEmpty) return identity;
    try {
      final site = jsonObject(
        await api.get('/platform-tenant/api/public/tenant-sites/${Uri.encodeComponent(subdomain)}'),
      );
      return {...identity, ...site};
    } catch (_) {
      return identity;
    }
  }

  Future<List<Json>> allowanceFields() async =>
      jsonRows(await api.get('$companyApi/membership-allowance-fields', authenticated: true));

  Future<Json> allowanceUsage(String companyId, String tenantId) async => jsonObject(
    await api.get(
      '${company(companyId)}/tenants/${Uri.encodeComponent(tenantId)}/membership-allowances',
      authenticated: true,
    ),
  );

  Future<List<Json>> relationships(String companyId) async => jsonRows(
    await api.get('${company(companyId)}/association-relationships', authenticated: true),
  );
}
