import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';

class JoinCountsState {
  const JoinCountsState({this.requests = -1, this.invitations = -1, this.failure});
  final int requests, invitations;
  final AppFailure? failure;
}

class JoinCountsCubit extends Cubit<JoinCountsState> {
  JoinCountsCubit(this.repository, this.company) : super(const JoinCountsState());
  final MembershipRepository repository;
  final String company;
  Future<void> load() => Future.wait([_count(false), _count(true)]);
  Future<void> _count(bool invitation) async {
    try {
      final page = invitation
          ? await repository.entries(company, 1, invitations: true)
          : await repository.entries(company, 1, applications: true);
      if (!isClosed) {
        emit(
          JoinCountsState(
            requests: invitation ? state.requests : page.total,
            invitations: invitation ? page.total : state.invitations,
            failure: state.failure,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          JoinCountsState(
            requests: state.requests,
            invitations: state.invitations,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }
}
