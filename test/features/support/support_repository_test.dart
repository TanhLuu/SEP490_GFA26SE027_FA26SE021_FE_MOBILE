import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/support/data/support_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fake_http_adapter.dart';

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
  const ticket = '22222222-2222-4222-8222-222222222222';
  const base = '/platform-tenant/api/companies/$company/support-requests';

  test(
    'server recipient options and chosen association stay on the company support channel',
    () async {
      const tenant = '33333333-3333-4333-8333-333333333333';
      final fake = FakeHttpAdapter({
        'GET $base/recipients': (_) => (
          200,
          [
            {'tenantId': tenant, 'displayName': 'Hiệp hội thử nghiệm'},
          ],
        ),
        'POST $base': (_) => (201, {'supportRequestId': ticket, 'recipientTenantId': tenant}),
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
      final repository = SupportRepository(
        ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens(),
      );
      expect((await repository.recipients(company)).single['tenantId'], tenant);
      await repository.create(company, {
        'category': 'MEMBERSHIP_RENEWAL',
        'subject': 'Hỏi',
        'description': 'Chi tiết',
        'recipientTenantId': tenant,
      });
      expect((fake.callsTo('POST $base').single.body as Map)['recipientTenantId'], tenant);
      expect((fake.callsTo('POST $base').single.body as Map)['category'], 'MEMBERSHIP_RENEWAL');
    },
  );

  test(
    'loads responsibility options and paginated targets from BE and sends only selected context',
    () async {
      const tenant = '33333333-3333-4333-8333-333333333333';
      final fake = FakeHttpAdapter({
        'GET $base/options': (_) => (
          200,
          [
            {
              'code': 'MEMBERSHIP_RENEWAL',
              'label': 'Gia hạn hội viên',
              'channel': 'BUSINESS_TO_AA',
              'objectType': 'MEMBERSHIP',
            },
          ],
        ),
        'GET $base/targets': (_) => (
          200,
          {
            'items': [
              {'id': ticket, 'label': 'Hồ sơ hội viên'},
            ],
            'page': 2,
            'hasMore': false,
          },
        ),
        'POST $base': (_) => (201, {'supportRequestId': ticket}),
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://gateway.test'))..httpClientAdapter = fake;
      final repository = SupportRepository(
        ApiClient(baseUrl: 'http://gateway.test', dio: dio)..tokens = _Tokens(),
      );
      expect((await repository.options(company)).single['channel'], 'BUSINESS_TO_AA');
      final targets = await repository.targets(company, 'MEMBERSHIP_RENEWAL', tenant, page: 2);
      expect(targets['page'], 2);
      await repository.create(company, {
        'category': 'MEMBERSHIP_RENEWAL',
        'subject': 'Gia hạn',
        'description': 'Chi tiết',
        'recipientTenantId': tenant,
        'relatedObjectId': ticket,
        'sourceScreen': 'Chi tiết hội viên',
        'scopeType': 'PLATFORM',
        'handlerUrl': '/admin/accounts/other',
      });
      final body = fake.callsTo('POST $base').single.body as Map;
      expect(body['relatedObjectId'], ticket);
      expect(body['sourceScreen'], 'Chi tiết hội viên');
      expect(body.containsKey('scopeType'), false);
      expect(body.containsKey('handlerUrl'), false);
    },
  );
}
