import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/membership_repository.dart';
import '../../../../core/error/as_failure.dart';

final class MembershipListState {
  const MembershipListState({
    this.rows = const [],
    this.loading = false,
    this.busy = false,
    this.failure,
    this.page = 0,
    this.total = 0,
    this.reloadRequired = false,
    this.acceptedApplicationId,
  });
  final List<MembershipRecord> rows;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final int page;
  final int total;
  final bool reloadRequired;
  final String? acceptedApplicationId;
  bool get hasMore => page * 20 < total;
}

class MembershipListCubit extends Cubit<MembershipListState> {
  MembershipListCubit(
    this.repository,
    this.companyId, {
    this.invitations = false,
    this.applications = false,
  }) : super(const MembershipListState());
  final MembershipRepository repository;
  final String companyId;
  final bool invitations;
  final bool applications;
  Future<void> load({bool more = false}) async {
    if (state.loading || state.busy) return;
    final previous = state;
    emit(
      MembershipListState(
        rows: previous.rows,
        loading: true,
        page: previous.page,
        total: previous.total,
      ),
    );
    try {
      final page = more ? previous.page + 1 : 1;
      final result = await repository.entries(
        companyId,
        page,
        applications: applications,
        invitations: invitations,
      );
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: more ? [...previous.rows, ...result.items] : result.items,
            page: result.page,
            total: result.total,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            failure: asFailure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }

  Future<void> respond(String id, bool accept) async {
    if (state.busy || state.loading || state.reloadRequired) return;
    final previous = state;
    emit(
      MembershipListState(
        rows: previous.rows,
        busy: true,
        page: previous.page,
        total: previous.total,
      ),
    );
    try {
      final result = await repository.answerInvitation(companyId, id, accept);
      if (!isClosed) {
        final applicationId = result;
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            acceptedApplicationId: applicationId,
            reloadRequired: true,
          ),
        );
        // Acceptance submits the approved dossier; membership still needs association approval and payment.
        if (!accept) await load();
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MembershipListState(
            rows: previous.rows,
            page: previous.page,
            total: previous.total,
            failure: asFailure(error),
            reloadRequired: true,
          ),
        );
      }
    }
  }
}
