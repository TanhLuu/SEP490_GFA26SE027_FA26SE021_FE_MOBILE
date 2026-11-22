import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/company_repository.dart';
import 'company_bloc.dart';

part 'public_company_event.dart';

/// Public preview uses the public boundary, so private owner fields cannot leak into the preview.
class PublicCompanyBloc extends Bloc<PublicCompanyEvent, CompanyState> {
  PublicCompanyBloc(this.repository, this.companyId) : super(const CompanyState()) {
    on<PublicCompanyLoadRequested>(_onLoad);
  }
  final CompanyRepository repository;
  final String companyId;
  Future<void> _onLoad(PublicCompanyLoadRequested event, Emitter<CompanyState> emit) async {
    if (state.loading) return;
    emit(const CompanyState(loading: true));
    try {
      final profile = await repository.publishedProfile(companyId);
      if (!isClosed) emit(CompanyState(profile: profile));
    } catch (error) {
      if (!isClosed) {
        emit(
          CompanyState(
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
