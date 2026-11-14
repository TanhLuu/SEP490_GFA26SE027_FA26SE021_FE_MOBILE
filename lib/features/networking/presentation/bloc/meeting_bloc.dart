import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'meeting_event.dart';

final class MeetingState {
  const MeetingState({
    this.meeting,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final Meeting? meeting;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class MeetingBloc extends Bloc<MeetingEvent, MeetingState> {
  MeetingBloc(this._repository, this._companyId, this._meetingId) : super(const MeetingState()) {
    on<MeetingLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<MeetingRespondRequested>(_onRespond);
    on<MeetingCancelRequested>((event, emit) => event.settle(() => _onCancel(event, emit)));
    on<MeetingCompleteRequested>(_onComplete);
    on<MeetingRescheduleRequested>((event, emit) => event.settle(() => _onReschedule(event, emit)));
  }
  final NetworkingRepository _repository;
  final String _companyId;
  final String _meetingId;

  Future<void> _onLoad(MeetingLoadRequested event, Emitter<MeetingState> emit) async {
    final MeetingLoadRequested(:keepActionFailure) = event;
    emit(MeetingState(meeting: state.meeting, actionFailure: keepActionFailure));
    try {
      final meeting = await _repository.meeting(_companyId, _meetingId);
      if (!isClosed) {
        emit(MeetingState(meeting: meeting, loading: false, actionFailure: keepActionFailure));
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MeetingState(meeting: state.meeting, loading: false, failure: communityFailure(error)),
        );
      }
    }
  }

  Future<void> _run(
    Emitter<MeetingState> emit,
    Future<void> Function(Meeting meeting) action,
  ) async {
    final meeting = state.meeting;
    if (meeting == null || state.busy) return;
    emit(MeetingState(meeting: meeting, loading: false, busy: true));
    try {
      await action(meeting);
      if (!isClosed) await _onLoad(MeetingLoadRequested(), emit);
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await _onLoad(MeetingLoadRequested(keepActionFailure: failure), emit);
      } else {
        emit(MeetingState(meeting: meeting, loading: false, actionFailure: failure));
      }
    }
  }

  Future<void> _onRespond(MeetingRespondRequested event, Emitter<MeetingState> emit) {
    final MeetingRespondRequested(:accept) = event;
    return _run(
      emit,
      (meeting) => _repository.respondMeeting(_companyId, meeting.meetingId, accept),
    );
  }

  Future<void> _onCancel(MeetingCancelRequested event, Emitter<MeetingState> emit) =>
      _run(emit, (meeting) => _repository.endMeeting(_companyId, meeting, 'cancel'));
  Future<void> _onComplete(MeetingCompleteRequested event, Emitter<MeetingState> emit) =>
      _run(emit, (meeting) => _repository.endMeeting(_companyId, meeting, 'complete'));
  Future<void> _onReschedule(MeetingRescheduleRequested event, Emitter<MeetingState> emit) {
    final MeetingRescheduleRequested(:startsAt, :endsAt) = event;
    return _run(
      emit,
      (meeting) => _repository.rescheduleMeeting(_companyId, meeting, startsAt, endsAt),
    );
  }
}
