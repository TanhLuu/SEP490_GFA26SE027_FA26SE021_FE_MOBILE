part of 'public_company_bloc.dart';

sealed class PublicCompanyEvent {
  const PublicCompanyEvent();
}

final class PublicCompanyLoadRequested extends PublicCompanyEvent {
  const PublicCompanyLoadRequested();
}
