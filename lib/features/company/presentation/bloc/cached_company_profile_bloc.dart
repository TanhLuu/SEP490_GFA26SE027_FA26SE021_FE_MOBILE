import '../../../../core/bloc/load_bloc.dart';
import '../../domain/company_profile_snapshot.dart';

import '../../domain/company_repository.dart';
import 'public_company_cache.dart';

class CachedCompanyProfileBloc extends LoadBloc<CompanyProfileSnapshot> {
  CachedCompanyProfileBloc(CompanyRepository repository, String company)
    : super(() => PublicCompanyCache.read(repository, company));
}
