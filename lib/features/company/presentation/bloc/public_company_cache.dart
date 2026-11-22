import '../../domain/company_profile_snapshot.dart';

import '../../domain/company_repository.dart';

abstract final class PublicCompanyCache {
  static final _profiles = <String, Future<CompanyProfileSnapshot>>{};
  static void forget(String company) => _profiles.remove(company);
  static Future<CompanyProfileSnapshot> read(CompanyRepository repository, String company) =>
      _profiles.putIfAbsent(
        company,
        () => repository.publishedProfile(company).catchError((Object e) {
          _profiles.remove(company);
          throw e;
        }),
      );
}
