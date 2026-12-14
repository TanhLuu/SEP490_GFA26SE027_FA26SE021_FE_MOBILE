import '../../../../core/network/request_id.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

part 'meeting_proposal_event.dart';

final class MeetingProposalState {
  const MeetingProposalState({this.submitting = false, this.failure, this.createdMeetingId});
  final bool submitting;
  final AppFailure? failure;
  final String? createdMeetingId;
}

/// Proposes a meeting from a conversation. The Backend invites the counterpart company's representative,
/// so the app sends no participant list.
class MeetingProposalBloc extends Bloc<MeetingProposalEvent, MeetingProposalState> {
  MeetingProposalBloc(this._repository, this._companyId, this._detail)
    : super(const MeetingProposalState()) {
    on<MeetingProposalSubmitted>(_onSubmit);
  }
  final NetworkingRepository _repository;
  final String _companyId;
  final ConnectionDetail _detail;
  final _requestIds = <Record, String>{};

  Future<void> _onSubmit(MeetingProposalSubmitted event, Emitter<MeetingProposalState> emit) async {
    if (state.submitting) return;
    emit(const MeetingProposalState(submitting: true));
    try {
      final id = await _repository.createMeeting(
        _companyId,
        _detail.connection.connectionId,
        clientRequestId: _requestIds.putIfAbsent((
          event.title,
          event.meetingType,
          event.startsAt,
          event.endsAt,
          event.description,
          event.meetingUrl,
          event.locationText,
          event.tenantId,
        ), newClientRequestId),
        title: event.title,
        meetingType: event.meetingType,
        startsAt: event.startsAt,
        endsAt: event.endsAt,
        description: event.description,
        meetingUrl: event.meetingUrl,
        locationText: event.locationText,
        tenantId: event.tenantId,
      );
      if (!isClosed) emit(MeetingProposalState(createdMeetingId: id));
    } catch (error) {
      if (!isClosed) emit(MeetingProposalState(failure: communityFailure(error)));
    }
  }
}
