import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_cubit.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/fake_http_adapter.dart';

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
  test(
    'assistant retry retains clientRequestId, creates once and resets only after success',
    () async {
      var fail = true;
      final fake = FakeHttpAdapter({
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
  test(
    'quota denial uses a new request on retry while transient failures retain identity',
    () async {
      var denied = true;
      final fake = FakeHttpAdapter({
        'POST $base': (_) => (200, {'conversationId': conversation}),
        'POST $base/$conversation/messages/stream': (_) => denied
            ? (403, {'code': 'MEMBERSHIP_BENEFIT_LIMIT_REACHED'})
            : (
                200,
                {
                  'status': 'SUCCEEDED',
                  'content': 'Recovered',
                  'citations': [],
                  'disclaimer': 'Policy',
                },
              ),
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
      final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
      final cubit = AssistantCubit(AssistantRepository(api), company, tenant);
      await cubit.send('question');
      expect(cubit.state.completed, 0);
      denied = false;
      await cubit.send('question');
      final calls = fake.callsTo('POST $base/$conversation/messages/stream');
      expect(
        (calls[0].body as Map)['clientRequestId'],
        isNot((calls[1].body as Map)['clientRequestId']),
      );
      expect(cubit.state.messages.last.text, 'Recovered');
      await cubit.close();
    },
  );
  test('streamed answer shows text while written, then keeps only the validated answer', () async {
    final fake = FakeHttpAdapter({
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
    final seen = <String>[];
    final watch = cubit.stream.listen((state) => seen.add(state.pendingText));
    await cubit.send('question');
    await Future<void>.delayed(Duration.zero);
    await watch.cancel();
    expect(seen, containsAllInOrder(['Phí ', 'Phí hội viên']));
    expect(cubit.state.pendingQuestion, isNull);
    expect(cubit.state.messages.map((m) => m.text), ['question', 'Phí hội viên [1]']);
    await cubit.close();
  });
  test('stream error after partial text fails the attempt and keeps no partial answer', () async {
    final fake = FakeHttpAdapter({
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
    await cubit.send('question');
    expect(cubit.state.failure?.code, 'AI_ASSISTANT_UNAVAILABLE');
    expect(cubit.state.messages, isEmpty);
    expect(cubit.state.pendingQuestion, isNull);
    await cubit.close();
  });
  test('B2B explanation uses owning Gateway route and preserves request identity', () async {
    const route =
        '/b2b-networking/api/companies/$company/b2b/needs/$conversation/recommendations/$tenant/explanation';
    final fake = FakeHttpAdapter({
      'POST $route': (_) => (200, {'explanationText': 'explanation', 'duplicate': false}),
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
    expect(
      await NetworkingRepository(
        api,
      ).explainRecommendation(company, conversation, tenant, tenant, conversation),
      'explanation',
    );
    expect(fake.requests.single.body, {'tenantId': tenant, 'clientRequestId': conversation});
  });
}
