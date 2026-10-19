import '../../../core/auth/access_context.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/iam_paths.dart';
import '../../../core/network/json_readers.dart';

const companyApi = '/company-membership/api';

class CompanyRepository {
  const CompanyRepository(this.api);
  final ApiClient api;

  /// Asks IAM which Company the signed-in account owns (`GET /api/accounts/me/company-access`).
  /// Null when IAM reports no live SYSTEM BUSINESS_OWNER @ COMPANY authority.
  Future<ResolvedAccess?> discoverOwner() async {
    final access = accessContextFromCompanyAccess(
      await api.get(IamPaths.myCompanyAccess, authenticated: true),
    );
    return access is ResolvedAccess ? access : null;
  }

  Future<Json> profile(String id) async =>
      jsonObject(await api.get('$companyApi/companies/$id', authenticated: true));
  Future<Json> publicPreview(String id) async =>
      jsonObject(await api.get('$companyApi/companies/$id/public-profile'));
  Future<List<Json>> industries(int page, String search) async => jsonRows(
    await api.get(
      '$companyApi/industries',
      query: {'page': page, 'pageSize': 20, 'search': search.isEmpty ? null : search},
      authenticated: true,
    ),
  );

  Future<void> save(String companyId, String resource, String? id, Json fields, int version) async {
    if (resource.isNotEmpty && (resource != 'industries' || id == null)) {
      throw ArgumentError('Only profile and industry updates are supported');
    }
    final path =
        '$companyApi/companies/$companyId${resource.isEmpty ? '' : '/industries/${Uri.encodeComponent(id!)}'}';
    await api.put(
      path,
      body: {...fields, 'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  /// Which profile fields guests may see (`PUT companies/{id}/public-profile-settings`).
  Future<void> savePublicSettings(String companyId, Json settings, int version) async {
    await api.put(
      '$companyApi/companies/${Uri.encodeComponent(companyId)}/public-profile-settings',
      body: {...settings, 'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  Future<void> remove(String companyId, String resource, String id, int version) async {
    if (resource != 'industries') throw ArgumentError('Only industry links can be removed');
    final path = '$companyApi/companies/$companyId/industries/${Uri.encodeComponent(id)}';
    await api.delete(
      path,
      body: {'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }
}
