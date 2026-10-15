import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/membership_repository.dart';

class MembershipBenefitsState {
  const MembershipBenefitsState({
    this.definitions = const [],
    this.usage = const [],
    this.busy = false,
    this.failure,
  });
  final List<Json> definitions, usage;
  final bool busy;
  final AppFailure? failure;
}

class MembershipBenefitsCubit extends Cubit<MembershipBenefitsState> {
  MembershipBenefitsCubit(this.repository, this.company, this.tenant, this.active)
    : super(const MembershipBenefitsState());
  final MembershipRepository repository;
  final String company, tenant;
  final bool active;
  Future<void> load() async {
    if (state.busy) return;
    emit(MembershipBenefitsState(definitions: state.definitions, usage: state.usage, busy: true));
    var definitions = state.definitions;
    try {
      definitions = await repository.benefitDefinitions();
      List<Json> usage = [];
      if (active) {
        try {
          usage = jsonRows((await repository.benefitUsage(company, tenant))['benefits']);
        } on AppFailure catch (error) {
          if (error.code != 'MEMBERSHIP_NOT_ACTIVE') rethrow;
        }
      }
      if (!isClosed) emit(MembershipBenefitsState(definitions: definitions, usage: usage));
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipBenefitsState(
            definitions: definitions,
            usage: state.usage,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
