import 'dart:typed_data';
import '../../../core/auth/access_context.dart';
import 'company_profile_snapshot.dart';
import 'company_industry.dart';
import 'company_standing.dart';

abstract interface class CompanyRepository {
  Future<ResolvedAccess?> discoverOwner();
  Future<CompanyProfileSnapshot> ownerProfile(String id);
  Future<CompanyProfileSnapshot> publishedProfile(String id);
  Future<List<CompanyIndustry>> industryCatalog(int page, String search);
  Future<CompanyStanding> standing(String id);
  Future<Uint8List> logo(String companyId);
  Future<void> uploadLogo(String companyId, String fileName, Uint8List bytes);
  Future<void> removeLogo(String companyId);
  Future<void> save(
    String companyId,
    String resource,
    String? id,
    Map<String, Object?> fields,
    int version,
  );
  Future<void> savePublicSettings(String companyId, Map<String, Object?> settings, int version);
  Future<void> remove(String companyId, String resource, String id, int version);
}
