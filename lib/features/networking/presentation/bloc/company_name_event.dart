part of 'company_name_bloc.dart';

sealed class CompanyNameEvent {
  const CompanyNameEvent();
}

final class CompanyNameLoadRequested extends CompanyNameEvent {
  const CompanyNameLoadRequested();
}
