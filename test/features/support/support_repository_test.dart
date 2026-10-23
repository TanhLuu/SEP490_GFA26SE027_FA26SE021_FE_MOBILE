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
        'category': 'Hội viên',
        'subject': 'Hỏi',
        'description': 'Chi tiết',
        'recipientTenantId': tenant,
      });
      expect((fake.callsTo('POST $base').single.body as Map)['recipientTenantId'], tenant);
    },
  );
}
