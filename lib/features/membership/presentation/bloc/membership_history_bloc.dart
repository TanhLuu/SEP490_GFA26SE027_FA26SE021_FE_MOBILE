import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';

class MembershipHistoryBloc extends LoadBloc<List<MembershipHistoryEntry>> {
  MembershipHistoryBloc(MembershipRepository repository, String company, String membership)
    : super(
        () => repository.membershipHistory(company, membership),
        initial: const LoadState(loading: false),
      );

  /// The history was asked for at least once (it starts idle).
  bool get requested => state.loading || state.data != null || state.failure != null;
}
