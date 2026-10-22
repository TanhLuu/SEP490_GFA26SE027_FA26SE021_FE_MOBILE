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
  test('streamed deltas stay hidden and only the validated answer is retained', () async {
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

  test('assistant parses citations from BE response and stores in AssistantMessage', () async {
    final fake = FakeHttpAdapter({
      'POST $base': (_) => (200, {'conversationId': conversation}),
      'POST $base/$conversation/messages/stream': (_) => (
        200,
        {
          'status': 'SUCCEEDED',
          'content': 'Quy định hội viên',
          'citations': [
            {
              'title': 'Điều lệ Hiệp hội 2026',
              'excerpt': 'Hội viên chính thức được tham gia biểu quyết.',
              'sourceType': 'ASSOCIATION_DOCUMENT',
              'externalDocumentId': 'doc-123',
              'score': 0.95,
              'sourceVersion': '1',
            },
          ],
          'disclaimer': 'Nội dung chỉ để tham khảo, không phải tư vấn pháp lý',
        },
      ),
    });
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens();
    final cubit = AssistantCubit(AssistantRepository(api), company, tenant);
    await cubit.send('Quyền lợi hội viên?');
    expect(cubit.state.messages, hasLength(2));
    final aiMessage = cubit.state.messages.last;
    expect(aiMessage.role, 'Trợ lý AI');
    expect(aiMessage.text, 'Quy định hội viên');
    expect(aiMessage.disclaimer, 'Nội dung chỉ để tham khảo, không phải tư vấn pháp lý');
    expect(aiMessage.citations, hasLength(1));
    expect(aiMessage.citations.first.title, 'Điều lệ Hiệp hội 2026');
    expect(aiMessage.citations.first.excerpt, 'Hội viên chính thức được tham gia biểu quyết.');
    expect(aiMessage.citations.first.score, 0.95);
    await cubit.close();
  });

  testWidgets('AssistantMessageCard displays Nguồn section when citations are present', (
    tester,
  ) async {
    const citation = AssistantCitation(
      title: 'Quy chế tài chính',
      excerpt: 'Đóng hội phí đúng hạn trước ngày 31/12.',
    );
    const message = AssistantMessage(
      'Trợ lý AI',
      'Thông tin về hội phí',
      citations: [citation],
      disclaimer: 'Tham khảo',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AssistantMessageCard(message: message)),
      ),
    );
    expect(find.text('Trợ lý AI'), findsOneWidget);
    expect(find.text('Nguồn:'), findsOneWidget);
    expect(find.text('Quy chế tài chính'), findsOneWidget);
    expect(find.text('Đóng hội phí đúng hạn trước ngày 31/12.'), findsOneWidget);
    expect(find.text('Tham khảo'), findsOneWidget);
  });
}
