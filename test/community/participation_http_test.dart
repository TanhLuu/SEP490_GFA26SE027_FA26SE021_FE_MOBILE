import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/ballot_bloc.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/survey_form_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration/http_gateway.dart';

class _TestSession extends Fake implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-token';
}

const _tenant = '/community-event/api/tenants/hn';
const _votePath = '$_tenant/voting-sessions/vote-a';
const _surveyPath = '$_tenant/surveys/survey-a';
const _ballot = {
  'votingSessionId': 'vote-a',
  'title': 'Kế hoạch',
  'status': 'OPEN',
  'opensAt': '2026-12-01T00:00:00Z',
  'closesAt': '2026-12-20T10:00:00Z',
  'resultVisibility': 'INTERNAL_ONLY',
  'hasVoted': false,
  'options': [
    {'votingOptionId': 'option-a', 'optionText': 'Đồng ý', 'sortOrder': 1},
  ],
};
const _survey = {
  'surveyId': 'survey-a',
  'title': 'Đào tạo',
  'status': 'OPEN',
  'anonymousResponse': false,
  'alreadySubmitted': false,
  'questions': [
    {'questionId': 'q1', 'questionType': 'TEXT', 'questionText': 'Hình thức?', 'sortOrder': 1},
  ],
};

void main() {
  late HttpGateway gateway;
  late ApiCommunityRepository repository;
  setUp(() {
    gateway = HttpGateway();
    final api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = gateway)
      ..tokens = _TestSession();
    repository = ApiCommunityRepository(api);
    addTearDown(gateway.assertDone);
  });

  test('a 409 rechecks voting once and skips unpublished internal results', () async {
    gateway.reply('GET', '$_votePath/participation', _ballot);
    gateway.reply('POST', '$_votePath/votes', {'status': 409}, status: 409);
    gateway.reply('GET', '$_votePath/participation', {
      ..._ballot,
      'status': 'CLOSED',
      'closedAt': '2026-12-20T15:00:00+07:00',
      'closeReason': 'Hết giờ họp',
    });
    final bloc = BallotBloc(repository, 'hn', 'vote-a', clock: () => DateTime.utc(2026, 12, 14));
    addTearDown(bloc.close);
    bloc.add(const BallotLoadRequested());
    await bloc.stream.firstWhere((state) => !state.loading);
    bloc.add(const BallotChooseRequested('option-a'));
    await bloc.ask(BallotCastRequested());
    expect(bloc.state.failure, isNull);
    expect(bloc.state.ballot?.hasVoted, isFalse);
    expect(bloc.state.ballot?.closeReason, 'Hết giờ họp');
    expect(bloc.state.ballot?.closedAt, DateTime.utc(2026, 12, 20, 8));
    expect(bloc.state.ballot?.closesAt, DateTime.utc(2026, 12, 20, 10));
    expect(bloc.state.results, isNull);
    expect(gateway.requests.map((request) => request.method), ['GET', 'POST', 'GET']);
    expect(gateway.requests[1].body, {'votingOptionId': 'option-a'});
  });

  test('refresh loads published results only after participation confirms publication', () async {
    final closed = {
      ..._ballot,
      'status': 'CLOSED',
      'resultVisibility': 'PUBLISHED_AFTER_CLOSE',
      'closedAt': '2026-12-20T08:00:00Z',
    };
    gateway.reply('GET', '$_tenant/voting-sessions/available?page=1&pageSize=20&view=closed', {
      'items': [closed],
      'totalCount': 1,
      'page': 1,
      'pageSize': 20,
    });
    gateway.reply('GET', '$_votePath/participation', closed);
    gateway.reply('GET', '$_votePath/participation', {
      ...closed,
      'publishedAt': '2026-12-20T08:30:00Z',
    });
    gateway.reply('GET', '$_votePath/published-results', {
      'totalEligible': 10,
      'totalVotesCast': 7,
      'turnoutPercentage': 70,
      'options': [],
    });
    final summary = (await repository.votingSessions('hn', 1, view: 'closed')).items.single;
    expect(summary.closedAt, DateTime.utc(2026, 12, 20, 8));
    expect(summary.closesAt, DateTime.utc(2026, 12, 20, 10));
    final bloc = BallotBloc(repository, 'hn', 'vote-a');
    addTearDown(bloc.close);
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.ballot?.closedAt, summary.closedAt);
    expect(bloc.state.results, isNull);
    expect(gateway.requests, hasLength(2));
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.results?.turnoutPercentage, 70);
    expect(gateway.requests.map((request) => request.uri.pathSegments.last), [
      'available',
      'participation',
      'participation',
      'published-results',
    ]);
  });

  test('a refresh removes the ballot and its published results if access was revoked', () async {
    gateway.reply('GET', '$_votePath/participation', {
      ..._ballot,
      'status': 'CLOSED',
      'resultVisibility': 'PUBLISHED_AFTER_CLOSE',
      'publishedAt': '2026-12-20T08:00:00Z',
    });
    gateway.reply('GET', '$_votePath/published-results', {
      'totalEligible': 10,
      'totalVotesCast': 7,
      'turnoutPercentage': 70,
      'options': [],
    });
    gateway.reply('GET', '$_votePath/participation', {'status': 403}, status: 403);
    final bloc = BallotBloc(repository, 'hn', 'vote-a');
    addTearDown(bloc.close);
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.results?.turnoutPercentage, 70);
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.failure?.category, FailureCategory.forbidden);
    expect(bloc.state.ballot, isNull);
    expect(bloc.state.results, isNull);
    expect(gateway.requests, hasLength(3));
  });

  Future<SurveyFormState> submit() async {
    final bloc = SurveyFormBloc(repository, 'hn', 'survey-a');
    addTearDown(bloc.close);
    bloc.add(const SurveyFormLoadRequested());
    await bloc.stream.firstWhere((state) => !state.loading);
    bloc.add(const SurveyFormSetTextRequested('q1', 'Bản nháp'));
    await bloc.stream.firstWhere((state) => state.answers.isNotEmpty);
    bloc.add(const SurveyFormSubmitted());
    final updated = await bloc.stream.firstWhere((state) => !state.loading && !state.submitting);
    expect(gateway.requests.map((request) => request.method), ['GET', 'POST', 'GET']);
    expect(gateway.requests[1].body, {
      'answers': [
        {'questionId': 'q1', 'textValue': 'Bản nháp'},
      ],
    });
    expect(updated.failure, isNull);
    expect(updated.canEdit, isFalse);
    expect(updated.answers, isEmpty);
    return updated;
  }

  test(
    'a 404 on submit reloads the cancellation reason through the participation endpoint',
    () async {
      gateway.reply('GET', '$_surveyPath/participation', _survey);
      gateway.reply('POST', '$_surveyPath/responses', {'status': 404}, status: 404);
      gateway.reply('GET', '$_surveyPath/participation', {
        ..._survey,
        'status': 'CANCELLED',
        'questions': [],
        'cancellationReason': 'Cần điều chỉnh',
      });
      final state = await submit();
      expect(state.survey?.cancelled, isTrue);
      expect(state.survey?.cancellationReason, 'Cần điều chỉnh');
      expect(state.submitted, isFalse);
    },
  );

  test('a 200 duplicate receipt with no timestamp loads the original named response', () async {
    gateway.reply('GET', '$_surveyPath/participation', _survey);
    gateway.reply('POST', '$_surveyPath/responses', {
      'alreadySubmitted': true,
      'responseId': null,
      'submittedAt': null,
    });
    gateway.reply('GET', '$_surveyPath/participation', {
      ..._survey,
      'alreadySubmitted': true,
      'submittedAt': '2026-12-14T07:30:00Z',
      'myAnswers': [
        {'questionId': 'q1', 'textValue': 'Trực tuyến'},
      ],
    });
    final state = await submit();
    expect(state.submitted, isTrue);
    expect(state.survey?.submittedAt, DateTime.utc(2026, 12, 14, 7, 30));
    expect(state.survey?.myAnswers['q1']?.text, 'Trực tuyến');
  });
}
