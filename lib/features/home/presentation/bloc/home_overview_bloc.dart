import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../../membership/domain/membership_repository.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'home_overview_event.dart';

/// What the Business home needs to follow, as on the Web home: memberships and their next step,
/// fees waiting for payment, join requests not yet sent and invitations waiting for an answer.
final class HomeOverviewState {
  const HomeOverviewState({
    this.memberships = const [],
    this.membershipTotal = 0,
    this.draftApplications = 0,
    this.pendingInvitations = 0,
    this.loading = false,
    this.failure,
  });
  final List<MembershipRecord> memberships;
  final int membershipTotal, draftApplications, pendingInvitations;
  final bool loading;
  final AppFailure? failure;

  /// Memberships whose fee invoice is issued and waits for the owner.
  List<MembershipRecord> get awaitingPayment => [
    for (final m in memberships)
      if (m.status == 'PENDING_FEE' && m.billingInvoiceId != null) m,
  ];
  bool get loaded => !loading && failure == null;
}

class HomeOverviewBloc extends Bloc<HomeOverviewEvent, HomeOverviewState> {
  HomeOverviewBloc(this.repository, this.companyId) : super(const HomeOverviewState()) {
    on<HomeOverviewLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
  }

  /// Null where the membership feature is not wired (some tests): the home then shows its links.
  final MembershipRepository? repository;
  final String companyId;

  Future<void> _onLoad(HomeOverviewLoadRequested event, Emitter<HomeOverviewState> emit) async {
    final repository = this.repository;
    if (state.loading || repository == null) return;
    emit(
      HomeOverviewState(
        memberships: state.memberships,
        membershipTotal: state.membershipTotal,
        draftApplications: state.draftApplications,
        pendingInvitations: state.pendingInvitations,
        loading: true,
      ),
    );
    try {
      final results = await Future.wait([
        repository.entries(companyId, 1),
        repository.entries(companyId, 1, applications: true),
        repository.entries(companyId, 1, invitations: true),
      ]);
      if (isClosed) return;
      emit(
        HomeOverviewState(
          memberships: results[0].items,
          membershipTotal: results[0].total,
          draftApplications: results[1].items.where((a) => a.status == 'DRAFT').length,
          pendingInvitations: results[2].items
              .where((i) => i.invitation?.status == 'PENDING')
              .length,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          HomeOverviewState(
            memberships: state.memberships,
            membershipTotal: state.membershipTotal,
            draftApplications: state.draftApplications,
            pendingInvitations: state.pendingInvitations,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
