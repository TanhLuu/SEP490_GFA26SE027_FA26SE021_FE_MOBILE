part of 'company_access_bloc.dart';

sealed class CompanyAccessEvent {
  const CompanyAccessEvent();
}

final class CompanyAccessDiscoverRequested extends CompanyAccessEvent {
  const CompanyAccessDiscoverRequested();
}

final class CompanyAccessCheckRequested extends CompanyAccessEvent with Reply<ResolvedAccess?> {
  CompanyAccessCheckRequested();
}
