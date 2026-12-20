import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration/http_gateway.dart';

class _TestSession extends Fake implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-token';
}

const _feed = '/community-event/api/tenants/hn/content/feed';

void main() {
  late HttpGateway gateway;
  late ApiCommunityRepository repository;
  var session = 'account-a';
  setUp(() {
    session = 'account-a';
    gateway = HttpGateway();
    final api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = gateway)
      ..tokens = _TestSession();
    repository = ApiCommunityRepository(api, sessionKey: () => session);
    addTearDown(gateway.assertDone);
  });

  List<String> reads() => [
    for (final request in gateway.requests)
      if (request.method == 'POST') request.uri.path,
  ];

  test('a read lost offline is sent again with the next read that gets through', () async {
    gateway.expectReply(
      'POST',
      '$_feed/article-a/read',
      () => null,
      failure: DioExceptionType.connectionError,
    );
    await expectLater(
      repository.readArticle('hn', 'article-a'),
      throwsA(isA<AppFailure>().having((f) => f.category, 'category', FailureCategory.network)),
    );

    gateway.reply('POST', '$_feed/article-b/read', null, status: 204);
    gateway.reply('POST', '$_feed/article-a/read', null, status: 204);
    await repository.readArticle('hn', 'article-b');
    await pumpEventQueue();

    expect(reads(), ['$_feed/article-a/read', '$_feed/article-b/read', '$_feed/article-a/read']);
    await repository.sendPendingReads();
    expect(reads(), hasLength(3), reason: 'nothing is left to send once it got through');
  });

  test(
    'a server error is kept; a refused read is dropped; another session never sends it',
    () async {
      gateway.reply('POST', '$_feed/article-a/read', {'status': 503}, status: 503);
      gateway.reply('POST', '$_feed/article-b/read', {'status': 404}, status: 404);
      await expectLater(repository.readArticle('hn', 'article-a'), throwsA(isA<AppFailure>()));
      await expectLater(repository.readArticle('hn', 'article-b'), throwsA(isA<AppFailure>()));

      session = 'account-b';
      await repository.sendPendingReads();
      expect(reads(), hasLength(2), reason: 'reads belong to the account that opened the article');

      session = 'account-a';
      gateway.reply('POST', '$_feed/article-a/read', null, status: 204);
      await repository.sendPendingReads();
      expect(reads().last, '$_feed/article-a/read');

      repository.forgetPendingReads();
      await repository.sendPendingReads();
      expect(reads(), hasLength(3));
    },
  );
}
