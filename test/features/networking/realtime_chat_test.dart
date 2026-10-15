import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/realtime_hub.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/networking_cubits.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fake_realtime_hub.dart';

const company = '11111111-1111-4111-8111-111111111111';
const connectionId = '66666666-6666-4666-8666-666666666666';
const conversationId = '77777777-7777-4777-8777-777777777777';

String path(String value) => '/b2b-networking/api/companies/$company/b2b$value';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

FakeHttpAdapter adapter() => FakeHttpAdapter({
  'GET ${path('/connections/$connectionId/conversation')}': (_) =>
      (200, {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'}),
  'GET ${path('/conversations/$conversationId/messages')}': (_) =>
      (200, {'items': <Object?>[], 'totalCount': 0, 'page': 1, 'pageSize': 50}),
});

NetworkingRepository repositoryWith(FakeHttpAdapter http, RealtimeHub? hub) => NetworkingRepository(
  ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = http)
    ..tokens = _Tokens(),
  hub: hub,
);

int messageReads(FakeHttpAdapter http) =>
    http.callsTo('GET ${path('/conversations/$conversationId/messages')}').length;

void main() {
  test('a pushed MessageSent re-reads the conversation and replaces HTTP polling', () async {
    final http = adapter();
    final hub = FakeHub();
    final cubit = ConversationCubit(
      repositoryWith(http, hub),
      company,
      connectionId,
      pollInterval: const Duration(milliseconds: 20),
    );
    await cubit.load();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(hub.joins.single.method, 'Subscribe');
    expect(hub.joins.single.args, [conversationId]);

    final afterLoad = messageReads(http);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(messageReads(http), afterLoad, reason: 'no polling while the hub is connected');

    hub.push('MessageSent', {'conversationId': 'OTHER', 'messageId': 'x'});
    hub.push('MessageSent', {'conversationId': conversationId.toUpperCase(), 'messageId': 'y'});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(messageReads(http), afterLoad + 1, reason: 'only this conversation triggers a re-read');

    await cubit.close();
    expect(hub.leaves.single.method, 'Unsubscribe');
  });

  test('polling resumes while the hub is reconnecting', () async {
    final http = adapter();
    final hub = FakeHub();
    final cubit = ConversationCubit(
      repositoryWith(http, hub),
      company,
      connectionId,
      pollInterval: const Duration(milliseconds: 20),
    );
    await cubit.load();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final before = messageReads(http);
    hub.drop();
    await Future<void>.delayed(const Duration(milliseconds: 70));
    expect(messageReads(http), greaterThan(before));
    await cubit.close();
  });

  test('without a hub the conversation keeps polling over HTTP', () async {
    final http = adapter();
    final cubit = ConversationCubit(
      repositoryWith(http, null),
      company,
      connectionId,
      pollInterval: const Duration(milliseconds: 20),
    );
    await cubit.load();
    final before = messageReads(http);
    await Future<void>.delayed(const Duration(milliseconds: 70));
    expect(messageReads(http), greaterThan(before));
    await cubit.close();
  });
}
