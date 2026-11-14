import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/company_repository.dart';
import '../../domain/company_standing.dart';

class CompanyStandingCubit extends LoadCubit<CompanyStanding> {
  CompanyStandingCubit(CompanyRepository repository, String company)
    : super(() => repository.standing(company));
}
