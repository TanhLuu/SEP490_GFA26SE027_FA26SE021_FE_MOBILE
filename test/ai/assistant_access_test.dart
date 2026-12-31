import 'package:bizconnect_mobile/core/bloc/bloc_reply.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'assistant_access_fakes.dart';

void main() {
  test('the server character limit permits 2000 characters and rejects an overlong draft', () {
    final allowance = assistantAllowanceFromJson(allowanceResponse(maximum: 2000));
    final state = AssistantState(
      allowance: allowance,
      checkingAccess: false,
      documentsReady: true,
      documents: const [AssistantDocument('document', 'Quy định hội viên', 1)],
    );
    expect(allowance.maximumChars, 2000);
    expect(state.canSend('a' * 2000), isTrue);
    expect(state.canSend('a' * 2001), isFalse);
  });

  test('zero allowance accepts an absent character cap without inventing one', () {
    final response = allowanceResponse(maximum: null, limit: 0, remaining: 0);
    for (final omit in [false, true]) {
      if (omit) response.remove('maxQuestionChars');
      final allowance = assistantAllowanceFromJson(response);
      expect(allowance.included, isFalse);
      expect(allowance.maximumChars, isNull);
      expect(allowance.limit, 0);
      expect(allowance.remaining, 0);
    }
  });

  test('zero allowance may retain a valid explicit cap but grants no permission', () {
    final allowance = assistantAllowanceFromJson(allowanceResponse(limit: 0, remaining: 0));
    expect(allowance.maximumChars, 100);
    expect(allowance.included, isFalse);
  });

  test('positive and exhausted allowances preserve the server values', () {
    for (final remaining in [0, 4, 10]) {
      final allowance = assistantAllowanceFromJson(allowanceResponse(remaining: remaining));
      expect(allowance.included, isTrue);
      expect(allowance.maximumChars, 100);
      expect(allowance.limit, 10);
      expect(allowance.remaining, remaining);
    }
  });

  test('positive allowance without a character cap means the AI service is not reachable', () {
    expect(
      () => assistantAllowanceFromJson(allowanceResponse(maximum: null)),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.code, 'code', 'AI_CONFIGURATION_INVALID')
            .having((e) => e.category, 'category', FailureCategory.server),
      ),
    );
  });

  for (final maximum in [0, -1, 100.0, '100', true]) {
    test('positive allowance rejects an unverified character cap: $maximum', () {
      expect(
        () => assistantAllowanceFromJson(allowanceResponse(maximum: maximum)),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'AI_ALLOWANCE_INVALID_RESPONSE')),
      );
    });
  }

  final malformed = [
    <String, dynamic>{},
    {'maxQuestionChars': 100, 'allowances': []},
    {'maxQuestionChars': 100, 'allowances': 'invalid'},
    {
      'maxQuestionChars': 100,
      'allowances': [
        {'fieldName': 'other', 'limit': 10, 'remaining': 10},
      ],
    },
    {
      'maxQuestionChars': 100,
      'allowances': [
        {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
        {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
      ],
    },
    allowanceResponse(limit: null),
    allowanceResponse(limit: '10'),
    allowanceResponse(limit: -1),
    allowanceResponse(remaining: null),
    allowanceResponse(remaining: '10'),
    allowanceResponse(remaining: -1),
    allowanceResponse(remaining: 11),
    allowanceResponse(maximum: null, limit: 0, remaining: 1),
  ];
  for (final (index, response) in malformed.indexed) {
    test('malformed allowance $index fails closed with a safe error code', () {
      expect(
        () => assistantAllowanceFromJson(response),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'AI_ALLOWANCE_INVALID_RESPONSE')),
      );
    });
  }

  Future<AssistantBloc> loaded(AccessAssistant repository) async {
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(bloc.close);
    await bloc.ask(AssistantLoadAccessRequested());
    return bloc;
  }

  test('a package without AI finishes checking but never creates a conversation', () async {
    final repository = AccessAssistant()
      ..response = allowanceResponse(maximum: null, limit: 0, remaining: 0);
    final bloc = await loaded(repository);
    expect(bloc.state.checkingAccess, isFalse);
    expect(bloc.state.allowanceFailure, isNull);
    expect(bloc.state.canSend('Question'), isFalse);
    bloc.add(const AssistantSendRequested('Question'));
    await pumpEventQueue();
    expect(bloc.state.failure?.code, 'MEMBERSHIP_BENEFIT_NOT_INCLUDED');
    expect(repository.created, 0);
    expect(repository.requests, isEmpty);
  });

  test('invalid positive allowance cannot create or send a question', () async {
    final repository = AccessAssistant()..response = allowanceResponse(maximum: 0);
    final bloc = await loaded(repository);
    expect(bloc.state.allowanceFailure?.code, 'AI_ALLOWANCE_INVALID_RESPONSE');
    expect(bloc.state.canSend('Question'), isFalse);
    bloc.add(const AssistantSendRequested('Question'));
    await pumpEventQueue();
    expect(repository.created, 0);
    expect(repository.requests, isEmpty);
  });

  test('failed refresh blocks a previously valid allowance until verification recovers', () async {
    final repository = AccessAssistant();
    final bloc = await loaded(repository);
    expect(bloc.state.canSend('Question'), isTrue);
    repository.accessError = const AppFailure(FailureCategory.network);
    await bloc.ask(AssistantLoadAccessRequested());
    expect(bloc.state.allowance, isNotNull);
    expect(bloc.state.allowanceFailure?.category, FailureCategory.network);
    expect(bloc.state.canSend('Question'), isFalse);
    bloc.add(const AssistantSendRequested('Question'));
    await pumpEventQueue();
    expect(repository.created, 0);
    expect(repository.requests, isEmpty);
    repository.accessError = null;
    await bloc.ask(AssistantLoadAccessRequested());
    expect(bloc.state.allowanceFailure, isNull);
    expect(bloc.state.canSend('Question'), isTrue);
  });

  test('a refreshed zero allowance revokes access and later recovery clears its denial', () async {
    final repository = AccessAssistant();
    final bloc = await loaded(repository);
    repository.response = allowanceResponse(maximum: null, limit: 0, remaining: 0);
    await bloc.ask(AssistantLoadAccessRequested());
    expect(bloc.state.allowance?.maximumChars, isNull);
    expect(bloc.state.allowance?.included, isFalse);
    bloc.add(const AssistantSendRequested('Question'));
    await pumpEventQueue();
    expect(repository.requests, isEmpty);
    repository.response = allowanceResponse();
    await bloc.ask(AssistantLoadAccessRequested());
    expect(bloc.state.failure, isNull);
    expect(bloc.state.canSend('Question'), isTrue);
  });
}
