import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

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

class MeetingCubit extends Cubit<MeetingState> {
  MeetingCubit(this._repository, this._companyId, this._meetingId) : super(const MeetingState());
  final NetworkingRepository _repository;
  final String _companyId;
  final String _meetingId;

  Future<void> load({AppFailure? keepActionFailure}) async {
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

  Future<void> _run(Future<void> Function(Meeting meeting) action) async {
    final meeting = state.meeting;
    if (meeting == null || state.busy) return;
    emit(MeetingState(meeting: meeting, loading: false, busy: true));
    try {
      await action(meeting);
      if (!isClosed) await load();
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await load(keepActionFailure: failure);
      } else {
        emit(MeetingState(meeting: meeting, loading: false, actionFailure: failure));
      }
    }
  }

  Future<void> respond(bool accept) =>
      _run((meeting) => _repository.respondMeeting(_companyId, meeting.meetingId, accept));
  Future<void> cancel() => _run((meeting) => _repository.endMeeting(_companyId, meeting, 'cancel'));
  Future<void> complete() =>
      _run((meeting) => _repository.endMeeting(_companyId, meeting, 'complete'));
  Future<void> reschedule(DateTime startsAt, DateTime endsAt) =>
      _run((meeting) => _repository.rescheduleMeeting(_companyId, meeting, startsAt, endsAt));
}
