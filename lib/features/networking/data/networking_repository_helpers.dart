const networkingRepositoryB2b = '/b2b-networking/api';

String networkingRepositoryCompany(String companyId) =>
    '$networkingRepositoryB2b/companies/${Uri.encodeComponent(companyId)}/b2b';

String networkingRepositoryTenant(String tenantId) =>
    '$networkingRepositoryB2b/tenants/${Uri.encodeComponent(tenantId)}/b2b';

String networkingRepositoryId(String value) => Uri.encodeComponent(value);
