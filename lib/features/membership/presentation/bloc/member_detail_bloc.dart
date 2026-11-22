import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/membership_repository.dart';
import '../../../../core/error/as_failure.dart';
import 'membership_version.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'member_detail_event.dart';

final class MemberDetailState {
  const MemberDetailState({
    this.member,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.reloadRequired = false,
  });
  final MembershipRecord? member;
  final bool loading, busy, reloadRequired;
  final AppFailure? failure;
  bool get writable => member != null && !loading && !busy && !reloadRequired;
}

class MemberDetailBloc extends Bloc<MemberDetailEvent, MemberDetailState> {
  MemberDetailBloc(this.repository, this.companyId, this.id) : super(const MemberDetailState()) {
    on<MemberDetailLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<MemberDetailLeaveRequested>((event, emit) => event.settle(() => _onLeave(event, emit)));
    on<MemberDetailLeaveCancellingPendingRequested>(
      (event, emit) => event.settle(() => _onLeaveCancellingPending(event, emit)),
    );
  }
  final MembershipRepository repository;
  final String companyId, id;
  Future<MembershipRecord> _snapshot() async {
    final member = await repository.readMembership(companyId, id);
    membershipVersion(member.version);
    return member;
  }

  Future<void> _onLoad(MemberDetailLoadRequested event, Emitter<MemberDetailState> emit) async {
    if (state.loading || state.busy) return;
    emit(MemberDetailState(member: state.member, loading: true));
    try {
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(
          MemberDetailState(member: state.member, failure: asFailure(error), reloadRequired: true),
        );
      }
    }
  }

  Future<void> _onLeave(MemberDetailLeaveRequested event, Emitter<MemberDetailState> emit) async {
    if (!state.writable || state.member!.status == 'CANCELLED') return;
    final old = state.member!;
    emit(MemberDetailState(member: old, busy: true));
    try {
      await repository.leave(companyId, id, membershipVersion(old.version));
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(MemberDetailState(member: old, failure: asFailure(error), reloadRequired: true));
      }
    }
  }

  Future<void> _onLeaveCancellingPending(
    MemberDetailLeaveCancellingPendingRequested event,
    Emitter<MemberDetailState> emit,
  ) async {
    if (state.busy || state.loading || state.member == null) return;
    final old = state.member!;
    emit(MemberDetailState(member: old, busy: true));
    try {
      final current = await _snapshot();
      if (current.status != 'CANCELLED') {
        await repository.leave(
          companyId,
          id,
          membershipVersion(current.version),
          cancelPendingPurchase: true,
        );
      }
      final fresh = await _snapshot();
      if (!isClosed) emit(MemberDetailState(member: fresh));
    } catch (error) {
      if (!isClosed) {
        emit(MemberDetailState(member: old, failure: asFailure(error), reloadRequired: true));
      }
    }
  }
}
