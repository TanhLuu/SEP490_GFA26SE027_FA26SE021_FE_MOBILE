import '../../../../core/bloc/load_bloc.dart';
import '../../domain/company_repository.dart';
import '../../domain/company_standing.dart';

class CompanyStandingBloc extends LoadBloc<CompanyStanding> {
  CompanyStandingBloc(CompanyRepository repository, String company)
    : super(() => repository.standing(company));
}
