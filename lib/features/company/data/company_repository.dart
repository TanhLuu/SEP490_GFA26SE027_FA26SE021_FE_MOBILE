import '../../../core/auth/access_context.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/iam_paths.dart';
import '../../../core/network/json_readers.dart';

const companyApi = '/company-membership/api';

class CompanyRepository {
  const CompanyRepository(this.api);
  final ApiClient api;

  Future<ResolvedAccess?> verifyOwner(String companyId) async {
    if (!isReference(companyId)) throw const AppFailure(FailureCategory.validation);
    final body = jsonObject(
      await api.get(
        IamPaths.myPermissions,
        query: {'scopeType': 'COMPANY', 'scopeId': companyId},
        authenticated: true,
      ),
    );
    final access = accessContextFromEffectivePermissions(body);
    return access is ResolvedAccess &&
            access.role == SystemRole.businessOwner &&
            access.scopeType == 'COMPANY' &&
            access.scopeId?.toLowerCase() == companyId.toLowerCase()
        ? access
        : null;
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
    final path =
        '$companyApi/companies/$companyId${resource.isEmpty ? '' : '/$resource'}${id == null ? '' : '/${Uri.encodeComponent(id)}'}';
    final body = {...fields, 'version': version};
    if (resource.isEmpty ||
        id != null ||
        resource == 'industries' ||
        resource == 'visibility-policies') {
      await api.put(path, body: body, authenticated: true);
    } else {
      await api.post(path, body: body, authenticated: true, replayOnUnauthorized: false);
    }
  }

  Future<void> remove(
    String companyId,
    String resource,
    String id,
    int version, {
    bool archive = false,
  }) async {
    final path = '$companyApi/companies/$companyId/$resource/${Uri.encodeComponent(id)}';
    if (archive) {
      await api.post(
        '$path/archive',
        body: {'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );
    } else {
      await api.delete(
        path,
        body: {'version': version},
        authenticated: true,
        replayOnUnauthorized: false,
      );
    }
  }
}
