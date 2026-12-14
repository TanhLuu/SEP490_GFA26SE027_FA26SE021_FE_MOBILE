import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import 'community_blocs_helpers.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'ballot_event.dart';

final class BallotState {
  const BallotState({
    this.ballot,
    this.loading = true,
    this.selectedOptionId,
    this.casting = false,
    this.failure,
    this.refreshFailure,
    this.votedNow = false,
    this.results,
  });
  final VotingParticipation? ballot;
  final bool loading;
  final String? selectedOptionId;
  final bool casting;
  final AppFailure? failure;
  final AppFailure? refreshFailure;
  final bool votedNow;
  final VotingResults? results;

  BallotState refreshing({AppFailure? error}) => BallotState(
    ballot: ballot,
    loading: error == null,
    selectedOptionId: selectedOptionId,
    failure: failure,
    refreshFailure: error,
    votedNow: votedNow,
    results: results,
  );

  bool get needsVoteCheck =>
      ballot?.status == 'OPEN' &&
      switch (failure?.category) {
        FailureCategory.network || FailureCategory.server || FailureCategory.unexpected => true,
        _ => false,
      };
}

class BallotBloc extends Bloc<BallotEvent, BallotState> {
  BallotBloc(this._repository, this._tenantId, this._sessionId, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const BallotState()) {
    on<BallotLoadRequested>((event, emit) => _onLoad(emit));
    on<BallotRefreshRequested>((event, emit) => event.settle(() => _onLoad(emit)));
    on<BallotChooseRequested>(_onChoose);
    on<BallotCastRequested>((event, emit) => event.settle(() => _onCast(event, emit)));
  }
  final CommunityRepository _repository;
  final String _tenantId;
  final String _sessionId;
  final DateTime Function() _clock;
  bool _reading = false;

  Future<void> _onLoad(Emitter<BallotState> emit) async {
    if (state.casting || _reading) return;
    await _read(emit);
  }

  Future<void> _read(Emitter<BallotState> emit, {AppFailure? conflict}) async {
    _reading = true;
    final previous = conflict == null && state.ballot != null ? state : null;
    emit(previous?.refreshing() ?? const BallotState());
    try {
      final ballot = await _repository.ballot(_tenantId, _sessionId);
      if (isClosed) return;
      VotingResults? results;
      AppFailure? failure;
      String? selectedOptionId;
      if (ballot.canRequestResults) {
        if (previous?.results == null) emit(BallotState(ballot: ballot));
        try {
          results = await _repository.publishedResults(_tenantId, _sessionId);
        } catch (error) {
          final problem = communityFailure(error);
          if (communityAccessLost(problem)) rethrow;
          if (problem.category != FailureCategory.notFound) failure = problem;
        }
      } else if (!ballot.hasVoted && ballot.acceptsVotesAt(_clock())) {
        failure = conflict;
        final selection = previous?.selectedOptionId;
        if (selection != null &&
            previous?.needsVoteCheck == false &&
            ballot.options.any((option) => option.votingOptionId == selection)) {
          selectedOptionId = selection;
        }
      }
      if (!isClosed) {
        emit(
          BallotState(
            ballot: ballot,
            loading: false,
            selectedOptionId: selectedOptionId,
            results: results,
            failure: failure,
          ),
        );
      }
    } catch (error) {
      if (isClosed) return;
      final failure = communityFailure(error);
      if (previous == null ||
          communityAccessLost(failure) ||
          failure.category == FailureCategory.notFound) {
        emit(BallotState(loading: false, failure: failure));
      } else {
        emit(previous.refreshing(error: failure));
      }
    } finally {
      _reading = false;
    }
  }

  void _onChoose(BallotChooseRequested event, Emitter<BallotState> emit) {
    final BallotChooseRequested(:optionId) = event;
    final ballot = state.ballot;
    if (ballot == null ||
        ballot.hasVoted ||
        state.loading ||
        state.casting ||
        state.needsVoteCheck ||
        !ballot.acceptsVotesAt(_clock())) {
      return;
    }
    if (!ballot.options.any((option) => option.votingOptionId == optionId)) return;
    emit(BallotState(ballot: ballot, loading: false, selectedOptionId: optionId));
  }

  Future<void> _onCast(BallotCastRequested event, Emitter<BallotState> emit) async {
    final ballot = state.ballot;
    final option = state.selectedOptionId;
    if (ballot == null ||
        option == null ||
        ballot.hasVoted ||
        state.loading ||
        state.casting ||
        state.needsVoteCheck) {
      return;
    }
    if (!ballot.acceptsVotesAt(_clock())) {
      await _read(emit);
      return;
    }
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
        if (communityAccessLost(failure) || failure.category == FailureCategory.notFound) {
          emit(BallotState(loading: false, failure: failure));
          return;
        }
        if (failure.category == FailureCategory.conflict) {
          await _read(emit, conflict: failure);
          return;
        }
        emit(
          BallotState(ballot: ballot, loading: false, selectedOptionId: option, failure: failure),
        );
      }
    }
  }
}
