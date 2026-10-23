import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_cubit.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_page.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/fakes.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic-token';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic-rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  const company = '11111111-1111-4111-8111-111111111111';
  const tenant = '22222222-2222-4222-8222-222222222222';
  const conversation = '33333333-3333-4333-8333-333333333333';
  const base = '/company-membership/api/companies/$company/tenants/$tenant/ai/conversations';
  testWidgets('assistant follows selected association and clears its previous draft', (
    tester,
  ) async {
    const other = '44444444-4444-4444-8444-444444444444';
    final fake = FakeHttpAdapter({
      'GET /company-membership/api/companies/$company/tenants/$tenant/ai/policy': (_) =>
          (200, {'disclaimer': ''}),
      'GET /company-membership/api/companies/$company/tenants/$tenant/membership-allowances': (_) =>
          (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'GET /company-membership/api/companies/$company/tenants/44444444-4444-4444-8444-444444444444/membership-allowances':
          (_) => (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'GET /company-membership/api/companies/$company/tenants/$other/ai/policy': (_) =>
          (200, {'disclaimer': ''}),
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
    final scope = CommunityScopeCubit(
      FakeCommunityRepository(
        values: const [
          CommunityAssociation(tenantId: tenant, name: 'Hiệp hội A', membershipStatus: 'ACTIVE'),
          CommunityAssociation(tenantId: other, name: 'Hiệp hội B', membershipStatus: 'ACTIVE'),
        ],
      ),
      company,
    );
    await scope.load();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: const NetworkingIdentity(companyId: company)),
          RepositoryProvider.value(value: NetworkingRepository(api)),
        ],
        child: BlocProvider.value(
          value: scope,
          child: const MaterialApp(home: AssistantPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đang hỏi về Hiệp hội A'), findsOneWidget);
    expect(find.text('Còn 10/10 lượt hỏi tháng này'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 100);
    expect(find.textContaining('Giải đáp từ tài liệu của hiệp hội đang chọn'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Nội dung riêng của A');
    scope.select(other);
    await tester.pumpAndSettle();
    expect(find.text('Đang hỏi về Hiệp hội B'), findsOneWidget);
    expect(find.text('Đang hỏi về Hiệp hội A'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(fake.callsTo('POST $base'), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await scope.close();
  });
  test(
    'assistant retry retains clientRequestId, creates once and resets only after success',
    () async {
      var fail = true;
      final fake = FakeHttpAdapter({
        'GET /company-membership/api/companies/$company/tenants/$tenant/ai/policy': (_) =>
            (200, {'disclaimer': ''}),
        'GET /company-membership/api/companies/$company/tenants/$tenant/membership-allowances':
            (_) => (
              200,
              {
                'maxQuestionChars': 100,
                'allowances': [
                  {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
                ],
              },
            ),
        'GET /company-membership/api/companies/$company/tenants/44444444-4444-4444-8444-444444444444/membership-allowances':
            (_) => (
              200,
              {
                'maxQuestionChars': 100,
                'allowances': [
                  {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
                ],
              },
            ),
        'POST $base': (_) => (200, {'conversationId': conversation}),
        'POST $base/$conversation/messages/stream': (_) => fail
            ? (503, {'code': 'AI_ASSISTANT_UNAVAILABLE'})
            : (200, {'status': 'SUCCEEDED', 'content': 'safe answer'}),
        'POST $base/$conversation/deactivate': (_) =>
            (200, {'conversationId': conversation, 'isActive': false}),
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
      final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
      final cubit = AssistantCubit(AssistantRepository(api), company, tenant);
      await cubit.loadPolicy();
      await cubit.send('question');
      expect(cubit.state.failure, isA<AppFailure>());
      expect(cubit.state.messages, isEmpty);
      fail = false;
      await cubit.send('question');
      final requests = fake.callsTo('POST $base/$conversation/messages/stream');
      expect(
        (requests[0].body as Map)['clientRequestId'],
        (requests[1].body as Map)['clientRequestId'],
      );
      expect(fake.callsTo('POST $base'), hasLength(1));
      expect(cubit.state.messages.last.text, 'safe answer');
      await cubit.reset();
      expect(cubit.state.messages, isEmpty);
      expect(fake.callsTo('POST $base/$conversation/deactivate'), hasLength(1));
      await cubit.close();
    },
  );

  test('streamed deltas stay hidden and only the validated answer is retained', () async {
    final fake = FakeHttpAdapter({
      'GET /company-membership/api/companies/$company/tenants/$tenant/ai/policy': (_) =>
          (200, {'disclaimer': ''}),
      'GET /company-membership/api/companies/$company/tenants/$tenant/membership-allowances': (_) =>
          (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'GET /company-membership/api/companies/$company/tenants/44444444-4444-4444-8444-444444444444/membership-allowances':
          (_) => (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'POST $base': (_) => (200, {'conversationId': conversation}),
      'POST $base/$conversation/messages/stream': (_) => (
        200,
        const EventStreamBody(
          'event: delta\ndata: {"text":"Phí "}\n\n'
          'event: delta\ndata: {"text":"hội viên"}\n\n'
          'event: done\ndata: {"status":"SUCCEEDED","content":"Phí hội viên [1]","citations":[]}\n\n',
        ),
      ),
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
    final cubit = AssistantCubit(AssistantRepository(api), company, tenant);
    await cubit.loadPolicy();
    final seen = <String?>[];
    final watch = cubit.stream.listen((state) => seen.add(state.pendingQuestion));
    await cubit.send('question');
    await Future<void>.delayed(Duration.zero);
    await watch.cancel();
    expect(seen, containsAllInOrder(['question', null]));
    expect(seen, isNot(contains('Phí ')));
    expect(cubit.state.pendingQuestion, isNull);
    expect(cubit.state.messages.map((m) => m.text), ['question', 'Phí hội viên [1]']);
    await cubit.close();
  });
  test('stream error after partial text fails the attempt and keeps no partial answer', () async {
    final fake = FakeHttpAdapter({
      'GET /company-membership/api/companies/$company/tenants/$tenant/ai/policy': (_) =>
          (200, {'disclaimer': ''}),
      'GET /company-membership/api/companies/$company/tenants/$tenant/membership-allowances': (_) =>
          (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'GET /company-membership/api/companies/$company/tenants/44444444-4444-4444-8444-444444444444/membership-allowances':
          (_) => (
            200,
            {
              'maxQuestionChars': 100,
              'allowances': [
                {'fieldName': 'aiQuestionsPerMonth', 'limit': 10, 'remaining': 10},
              ],
            },
          ),
      'POST $base': (_) => (200, {'conversationId': conversation}),
      'POST $base/$conversation/messages/stream': (_) => (
        200,
        const EventStreamBody(
          'event: delta\ndata: {"text":"Một phần"}\n\n'
          'event: error\ndata: {"code":"AI_ASSISTANT_UNAVAILABLE"}\n\n',
        ),
      ),
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
    final cubit = AssistantCubit(AssistantRepository(api), company, tenant);
    await cubit.loadPolicy();
    await cubit.send('question');
    expect(cubit.state.failure?.code, 'AI_ASSISTANT_UNAVAILABLE');
    expect(cubit.state.messages, isEmpty);
    expect(cubit.state.pendingQuestion, isNull);
    await cubit.close();
  });
}
