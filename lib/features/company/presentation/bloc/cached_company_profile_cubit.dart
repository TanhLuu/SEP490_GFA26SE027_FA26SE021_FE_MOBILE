import '../../domain/company_profile_snapshot.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/company_repository.dart';
import '../../data/public_company_cache.dart';

class CachedCompanyProfileCubit extends LoadCubit<CompanyProfileSnapshot> {
  CachedCompanyProfileCubit(CompanyRepository repository, String company)
    : super(() => PublicCompanyCache.read(repository, company));
}
