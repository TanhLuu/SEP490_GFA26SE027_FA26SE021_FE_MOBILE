import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/membership_repository.dart';
import '../../../../core/error/as_failure.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'membership_list_event.dart';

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

class MembershipListBloc extends Bloc<MembershipListEvent, MembershipListState> {
  MembershipListBloc(
    this.repository,
    this.companyId, {
    this.invitations = false,
    this.applications = false,
  }) : super(const MembershipListState()) {
    on<MembershipListLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<MembershipListRespondRequested>(
      (event, emit) => event.settle(() => _onRespond(event, emit)),
    );
  }
  final MembershipRepository repository;
  final String companyId;
  final bool invitations;
  final bool applications;
  Future<void> _onLoad(MembershipListLoadRequested event, Emitter<MembershipListState> emit) async {
    final MembershipListLoadRequested(:more) = event;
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

  Future<void> _onRespond(
    MembershipListRespondRequested event,
    Emitter<MembershipListState> emit,
  ) async {
    final MembershipListRespondRequested(:id, :accept) = event;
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
        if (applicationId == null) await _onLoad(MembershipListLoadRequested(), emit);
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
