import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../data/community_repository.dart';
import '../../domain/community_models.dart';

AppFailure communityFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

// ── Association scope ───────────────────────────────────────────────────────────────────

final class CommunityScopeState {
  const CommunityScopeState({
    this.associations = const [],
    this.selectedTenantId,
    this.loading = true,
    this.failure,
  });
  final List<CommunityAssociation> associations;
  final String? selectedTenantId;
  final bool loading;
  final AppFailure? failure;

  CommunityAssociation? get current {
    for (final association in associations) {
      if (association.tenantId == selectedTenantId) return association;
    }
    return associations.isEmpty ? null : associations.first;
  }
}

/// Which association's community the BUSINESS_OWNER is browsing. The choice is only made among the
/// Company's own memberships; it never grants anything (Community re-verifies every request).
class CommunityScopeCubit extends Cubit<CommunityScopeState> {
  CommunityScopeCubit(this._repository, this._companyId) : super(const CommunityScopeState());
  final CommunityRepository _repository;
  final String _companyId;
  int _loadVersion = 0;

  Future<void> load() async {
    final version = ++_loadVersion;
    emit(
      CommunityScopeState(
        associations: state.associations,
        selectedTenantId: state.selectedTenantId,
      ),
    );
    try {
      final associations = await _repository.associations(_companyId);
      if (!isClosed && version == _loadVersion) {
        emit(
          CommunityScopeState(
            associations: associations,
            selectedTenantId: state.selectedTenantId,
            loading: false,
          ),
        );
      }
    } catch (error) {
      if (!isClosed && version == _loadVersion) {
        emit(CommunityScopeState(loading: false, failure: communityFailure(error)));
      }
    }
  }

  void select(String tenantId) {
    if (state.associations.any((association) => association.tenantId == tenantId)) {
      emit(
        CommunityScopeState(
          associations: state.associations,
          selectedTenantId: tenantId,
          loading: false,
        ),
      );
    }
  }
}

// ── Server-paged lists (load more) ──────────────────────────────────────────────────────

final class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.failure,
  });
  final List<T> items;
  final int page;
  final int total;
  final bool loading;
  final AppFailure? failure;
  bool get hasMore => items.length < total;
  bool get isEmpty => !loading && failure == null && page > 0 && items.isEmpty;
}

class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit(this._fetch) : super(PagedState<T>());
  final Future<CommunityPage<T>> Function(int page) _fetch;

  /// Reloads from page 1 (pull-to-refresh, retry, after a mutation).
  Future<void> refresh() => _load(1);

  Future<void> loadMore() async {
    if (!state.hasMore) return;
    await _load(state.page + 1);
  }

  Future<void> _load(int page) async {
    if (state.loading) return;
    final previous = state;
    emit(
      PagedState(items: previous.items, page: previous.page, total: previous.total, loading: true),
    );
    try {
      final result = await _fetch(page);
      if (!isClosed) {
        emit(
          PagedState(
            items: page == 1 ? result.items : [...previous.items, ...result.items],
            page: result.page,
            total: result.totalCount,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          PagedState(
            items: previous.items,
            page: previous.page,
            total: previous.total,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }
}

// ── Single resource ─────────────────────────────────────────────────────────────────────

final class LoadState<T> {
  const LoadState({this.data, this.loading = true, this.failure});
  final T? data;
  final bool loading;
  final AppFailure? failure;
}

class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(this._load) : super(LoadState<T>());
  final Future<T> Function() _load;

  Future<void> load() async {
    emit(LoadState(data: state.data));
    try {
      final data = await _load();
      if (!isClosed) emit(LoadState(data: data, loading: false));
    } catch (error) {
      if (!isClosed) {
        emit(LoadState(data: state.data, loading: false, failure: communityFailure(error)));
      }
    }
  }
}

// ── Survey response ─────────────────────────────────────────────────────────────────────

/// Draft answer for one question; kept in the cubit so a failed validation never loses input.
final class AnswerDraft {
  const AnswerDraft({this.text = '', this.number = '', this.optionIds = const []});
  final String text;
  final String number;
  final List<String> optionIds;
}

final class SurveyFormState {
  const SurveyFormState({
    this.survey,
    this.loading = true,
    this.answers = const {},
    this.errors = const {},
    this.submitting = false,
    this.failure,
    this.submittedAt,
    this.submitted = false,
  });
  final SurveyParticipation? survey;
  final bool loading;
  final Map<String, AnswerDraft> answers;
  final Map<String, String> errors;
  final bool submitting;
  final AppFailure? failure;
  final DateTime? submittedAt;
  final bool submitted;

  SurveyFormState copy({
    SurveyParticipation? survey,
    bool? loading,
    Map<String, AnswerDraft>? answers,
    Map<String, String>? errors,
    bool? submitting,
    AppFailure? failure,
    DateTime? submittedAt,
    bool? submitted,
  }) => SurveyFormState(
    survey: survey ?? this.survey,
    loading: loading ?? this.loading,
    answers: answers ?? this.answers,
    errors: errors ?? this.errors,
    submitting: submitting ?? this.submitting,
    failure: failure,
    submittedAt: submittedAt ?? this.submittedAt,
    submitted: submitted ?? this.submitted,
  );
}

final _decimal = RegExp(r'^-?\d+(?:[.,]\d{1,4})?$');
const ratingScale = [1, 2, 3, 4, 5];

class SurveyFormCubit extends Cubit<SurveyFormState> {
  SurveyFormCubit(this._repository, this._tenantId, this._surveyId)
    : super(const SurveyFormState());
  final CommunityRepository _repository;
  final String _tenantId;
  final String _surveyId;

  Future<void> load() async {
    emit(state.copy(loading: true));
    try {
      final survey = await _repository.survey(_tenantId, _surveyId);
      if (!isClosed) {
        emit(state.copy(survey: survey, loading: false, submitted: survey.alreadySubmitted));
      }
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    }
  }

  void _update(String questionId, AnswerDraft Function(AnswerDraft) change) {
    final answers = Map.of(state.answers);
    answers[questionId] = change(answers[questionId] ?? const AnswerDraft());
    final errors = Map.of(state.errors)..remove(questionId);
    emit(state.copy(answers: answers, errors: errors));
  }

  void setText(String questionId, String value) => _update(
    questionId,
    (a) => AnswerDraft(text: value, number: a.number, optionIds: a.optionIds),
  );
  void setNumber(String questionId, String value) =>
      _update(questionId, (a) => AnswerDraft(text: a.text, number: value, optionIds: a.optionIds));
  void selectSingle(String questionId, String optionId) => _update(
    questionId,
    (a) => AnswerDraft(text: a.text, number: a.number, optionIds: [optionId]),
  );
  void toggleMultiple(String questionId, String optionId, bool selected) => _update(
    questionId,
    (a) => AnswerDraft(
      text: a.text,
      number: a.number,
      optionIds: selected
          ? {...a.optionIds, optionId}.toList()
          : a.optionIds.where((id) => id != optionId).toList(),
    ),
  );

  static bool _answered(SurveyQuestion question, AnswerDraft draft) => switch (question.type) {
    SurveyQuestionType.text => draft.text.trim().isNotEmpty,
    SurveyQuestionType.number || SurveyQuestionType.rating => draft.number.trim().isNotEmpty,
    _ => draft.optionIds.isNotEmpty,
  };

  Future<void> submit() async {
    final survey = state.survey;
    if (survey == null || state.submitting || state.submitted) return;
    final errors = <String, String>{};
    final answers = <SurveyAnswer>[];
    for (final question in survey.questions) {
      final draft = state.answers[question.questionId] ?? const AnswerDraft();
      if (!_answered(question, draft)) {
        if (question.isRequired) errors[question.questionId] = 'Câu hỏi này bắt buộc.';
        continue;
      }
      switch (question.type) {
        case SurveyQuestionType.text:
          if (draft.text.length > 10000) {
            errors[question.questionId] = 'Câu trả lời tối đa 10.000 ký tự.';
          } else {
            answers.add(SurveyAnswer.text(question.questionId, draft.text.trim()));
          }
        case SurveyQuestionType.number || SurveyQuestionType.rating:
          final raw = draft.number.trim();
          if (question.type == SurveyQuestionType.rating && !RegExp(r'^[1-5]$').hasMatch(raw)) {
            errors[question.questionId] = 'Chọn điểm từ 1 đến 5.';
          } else if (!_decimal.hasMatch(raw)) {
            errors[question.questionId] = 'Nhập một số (tối đa 4 chữ số thập phân).';
          } else {
            answers.add(
              SurveyAnswer.number(question.questionId, num.parse(raw.replaceAll(',', '.'))),
            );
          }
        case SurveyQuestionType.singleChoice || SurveyQuestionType.multipleChoice:
          answers.add(SurveyAnswer.options(question.questionId, draft.optionIds));
      }
    }
    if (errors.isNotEmpty) {
      emit(state.copy(errors: errors));
      return;
    }
    emit(state.copy(submitting: true, errors: const {}));
    try {
      final submittedAt = await _repository.submitSurvey(_tenantId, _surveyId, answers);
      if (!isClosed) emit(state.copy(submitting: false, submittedAt: submittedAt, submitted: true));
    } catch (error) {
      if (!isClosed) emit(state.copy(submitting: false, failure: communityFailure(error)));
    }
  }
}

// ── Ballot ──────────────────────────────────────────────────────────────────────────────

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
