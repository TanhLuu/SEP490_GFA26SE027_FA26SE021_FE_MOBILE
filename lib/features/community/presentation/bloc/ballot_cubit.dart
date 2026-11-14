import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import 'community_cubits_helpers.dart';

final class BallotState {
  const BallotState({
    this.ballot,
    this.loading = true,
    this.selectedOptionId,
    this.casting = false,
    this.failure,
    this.votedNow = false,
    this.results,
    this.resultsUnpublished = false,
  });
  final VotingParticipation? ballot;
  final bool loading;
  final String? selectedOptionId;
  final bool casting;
  final AppFailure? failure;
  final bool votedNow;
  final VotingResults? results;
  final bool resultsUnpublished;
}

class BallotCubit extends Cubit<BallotState> {
  BallotCubit(this._repository, this._tenantId, this._sessionId) : super(const BallotState());
  final CommunityRepository _repository;
  final String _tenantId;
  final String _sessionId;

  Future<void> load() async {
    emit(const BallotState());
    try {
      final ballot = await _repository.ballot(_tenantId, _sessionId);
      VotingResults? results;
      var unpublished = false;
      if (ballot.status == 'CLOSED') {
        try {
          results = await _repository.publishedResults(_tenantId, _sessionId);
        } on AppFailure catch (failure) {
          if (failure.category != FailureCategory.notFound) rethrow;
          unpublished = true;
        }
      }
      if (!isClosed) {
        emit(
          BallotState(
            ballot: ballot,
            loading: false,
            results: results,
            resultsUnpublished: unpublished,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) emit(BallotState(loading: false, failure: communityFailure(error)));
    }
  }

  void choose(String optionId) {
    final ballot = state.ballot;
    if (ballot == null || ballot.hasVoted || state.casting) return;
    emit(BallotState(ballot: ballot, loading: false, selectedOptionId: optionId));
  }

  Future<void> cast() async {
    final ballot = state.ballot;
    final option = state.selectedOptionId;
    if (ballot == null || option == null || ballot.hasVoted || state.casting) return;
    emit(BallotState(ballot: ballot, loading: false, selectedOptionId: option, casting: true));
    try {
      await _repository.castVote(_tenantId, _sessionId, option);
      if (!isClosed) {
        emit(
          BallotState(
            ballot: ballot.voted(),
            loading: false,
            selectedOptionId: option,
            votedNow: true,
          ),
        );
      }
    } catch (error) {
      final failure = communityFailure(error);
      if (!isClosed) {
        // A duplicate (409) means this Company already voted (another device/tab): show that state.
        emit(
          BallotState(
            ballot: failure.category == FailureCategory.conflict ? ballot.voted() : ballot,
            loading: false,
            selectedOptionId: option,
            failure: failure,
          ),
        );
      }
    }
  }
}
