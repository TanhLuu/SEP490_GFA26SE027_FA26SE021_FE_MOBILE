import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import '../../domain/membership_repository.dart';

class MembershipAllowancesState {
  const MembershipAllowancesState({
    this.fields = const [],
    this.usage = const [],
    this.busy = false,
    this.failure,
  });
  final List<AllowanceField> fields;
  final List<AllowanceUsage> usage;
  final bool busy;
  final AppFailure? failure;
}

class MembershipAllowancesCubit extends Cubit<MembershipAllowancesState> {
  MembershipAllowancesCubit(this.repository, this.company, this.tenant, this.active)
    : super(const MembershipAllowancesState());
  final MembershipRepository repository;
  final String company, tenant;
  final bool active;
  Future<void> load() async {
    if (state.busy) return;
    emit(MembershipAllowancesState(fields: state.fields, usage: state.usage, busy: true));
    var fields = state.fields;
    try {
      fields = await repository.allowanceDefinitions();
      List<AllowanceUsage> usage = [];
      if (active) {
        try {
          usage = await repository.membershipUsage(company, tenant);
        } on AppFailure catch (error) {
          if (error.code != 'MEMBERSHIP_NOT_ACTIVE') rethrow;
        }
      }
      if (!isClosed) emit(MembershipAllowancesState(fields: fields, usage: usage));
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipAllowancesState(
            fields: fields,
            usage: state.usage,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
