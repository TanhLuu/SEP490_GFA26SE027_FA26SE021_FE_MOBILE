import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

final class MeetingProposalState {
  const MeetingProposalState({
    this.candidates = const [],
    this.candidateNames = const {},
    this.loading = true,
    this.submitting = false,
    this.failure,
    this.createdMeetingId,
  });
  final List<String> candidates;
  final Map<String, String> candidateNames;
  final bool loading;
  final bool submitting;
  final AppFailure? failure;
  final String? createdMeetingId;
}

/// Invites only the connected counterpart representatives verified by IAM through the Backend.
class MeetingProposalCubit extends Cubit<MeetingProposalState> {
  MeetingProposalCubit(this._repository, this._companyId, this._detail)
    : super(const MeetingProposalState());
  final NetworkingRepository _repository;
  final String _companyId;
  final ConnectionDetail _detail;

  Future<void> load() async {
    try {
      final people = await _repository.connectionParticipants(
        _companyId,
        _detail.connection.connectionId,
      );
      if (isClosed) return;
      emit(
        MeetingProposalState(
          candidates: people.map((x) => x.accountId).toList(),
          candidateNames: {
            for (final person in people) person.accountId.toLowerCase(): person.displayName,
          },
          loading: false,
        ),
      );
    } catch (error) {
      if (!isClosed) emit(MeetingProposalState(loading: false, failure: communityFailure(error)));
    }
  }

  Future<void> submit({
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    required List<String> invited,
    String? tenantId,
    String? description,
    String? meetingUrl,
    String? locationText,
  }) async {
    if (state.submitting) return;
    emit(
      MeetingProposalState(
        candidates: state.candidates,
        candidateNames: state.candidateNames,
        loading: false,
        submitting: true,
      ),
    );
    final counterpart = _detail.connection.counterpartOf(_companyId);
    try {
      final id = await _repository.createMeeting(
        _companyId,
        _detail.connection.connectionId,
        title: title,
        meetingType: meetingType,
        startsAt: startsAt,
        endsAt: endsAt,
        description: description,
        meetingUrl: meetingUrl,
        locationText: locationText,
        tenantId: tenantId,
        invited: [for (final accountId in invited) (companyId: counterpart, accountId: accountId)],
      );
      if (!isClosed) {
        emit(
          MeetingProposalState(
            candidates: state.candidates,
            candidateNames: state.candidateNames,
            loading: false,
            createdMeetingId: id,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          MeetingProposalState(
            candidates: state.candidates,
            candidateNames: state.candidateNames,
            loading: false,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }
}
