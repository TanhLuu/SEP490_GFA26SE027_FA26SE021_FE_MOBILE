import '../domain/company_repository.dart';
export '../domain/company_repository.dart';
import '../domain/company_profile_snapshot.dart';
import '../domain/company_industry.dart';
import 'company_profile_mapping.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/auth/access_context.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/iam_paths.dart';
import '../../../core/network/json_readers.dart';
import '../domain/company_standing.dart';

const companyApi = '/company-membership/api';

class ApiCompanyRepository implements CompanyRepository {
  const ApiCompanyRepository(this.api);
  final ApiClient api;
  @override
  Future<CompanyStanding> standing(String id) async {
    final company = jsonObject((await profile(id))['company']);
    return CompanyStanding(
      suspended: textOf(company, 'status') == 'SUSPENDED',
      reason: textOf(company, 'statusReason'),
    );
  }

  @override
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

  @override
  /// The company logo (PNG/JPEG ≤ 2 MB), replacing the previous one.
  Future<void> uploadLogo(String companyId, String fileName, Uint8List bytes) async {
    final png = fileName.toLowerCase().endsWith('.png');
    await api.upload(
      '$companyApi/companies/${Uri.encodeComponent(companyId)}/logo',
      FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(png ? 'image/png' : 'image/jpeg'),
        ),
      }),
      replace: true,
    );
  }

  @override
  Future<void> removeLogo(String companyId) async => api.delete(
    '$companyApi/companies/${Uri.encodeComponent(companyId)}/logo',
    authenticated: true,
    replayOnUnauthorized: false,
  );

  @override
  /// Logo bytes of any active company; 404 when it has none.
  Future<Uint8List> logo(String companyId) =>
      api.download('$companyApi/companies/${Uri.encodeComponent(companyId)}/logo');

  Future<Json> publicPreview(String id) async =>
      jsonObject(await api.get('$companyApi/companies/$id/public-profile'));
  Future<List<Json>> industries(int page, String search) async => jsonRows(
    await api.get(
      '$companyApi/industries',
      query: {'page': page, 'pageSize': 20, 'search': search.isEmpty ? null : search},
      authenticated: true,
    ),
  );

  @override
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

  @override
  /// Which profile fields guests may see (`PUT companies/{id}/public-profile-settings`).
  Future<void> savePublicSettings(String companyId, Json settings, int version) async {
    await api.put(
      '$companyApi/companies/${Uri.encodeComponent(companyId)}/public-profile-settings',
      body: {...settings, 'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  @override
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

  @override
  Future<CompanyProfileSnapshot> ownerProfile(String id) async =>
      companyProfileFromJson(await profile(id));
  @override
  Future<CompanyProfileSnapshot> publishedProfile(String id) async =>
      companyProfileFromJson(await publicPreview(id));
  @override
  Future<List<CompanyIndustry>> industryCatalog(int page, String search) async =>
      (await industries(page, search)).map(companyIndustryFromJson).toList();
}
