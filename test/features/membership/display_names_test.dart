import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  late FakeHttpAdapter adapter;
  late MembershipRepository repository;
  const path = '/company-membership/api/companies/company/memberships';
  setUp(() {
    adapter = FakeHttpAdapter({
      'GET $path': (_) => (
        200,
        {
          'items': [
            {
              'membershipId': 'first',
              'tenantId': 'tenant',
              'companyId': 'company',
              'packageId': 'package',
              'companyName': 'Minh Phát',
              'packageName': 'Đối tác năm',
            },
            {'membershipId': 'second', 'tenantId': 'tenant', 'companyId': 'company'},
          ],
          'page': 1,
          'total': 2,
        },
      ),
      'GET /platform-tenant/api/associations/tenant/colors': (_) =>
          (200, {'tenantId': 'tenant', 'displayName': 'Hòa Bình'}),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = _Tokens();
    repository = MembershipRepository(api);
  });
  test(
    'reads names without replacing IDs and deduplicates association identity lookups per page',
    () async {
      final result = await repository.memberships('company', 1);
      expect(result.items.first['tenantName'], 'Hòa Bình');
      expect(result.items.first['packageName'], 'Đối tác năm');
      expect(result.items.first['tenantId'], 'tenant');
      expect(result.items.first['packageId'], 'package');
      expect(adapter.callsTo('GET /platform-tenant/api/associations/tenant/colors'), hasLength(1));
      expect(adapter.requests.every((r) => r.method == 'GET'), isTrue);
    },
  );
  test(
    'an inaccessible display name does not hide memberships or expose a UUID as a name',
    () async {
      adapter.routes['GET /platform-tenant/api/associations/tenant/colors'] = (_) =>
          (404, {'code': 'NOT_FOUND'});
      final result = await repository.memberships('company', 1);
      expect(result.items, hasLength(2));
      expect(result.items.first['tenantName'], 'Chưa có tên hiệp hội');
      expect(result.items.first['tenantId'], 'tenant');
    },
  );
  test('invitation wrapper preserves effective status and the proposed package name', () async {
    adapter.routes['GET /company-membership/api/companies/company/membership-invitations'] = (_) =>
        (
          200,
          {
            'items': [
              {
                'invitation': {
                  'invitationId': 'invite',
                  'tenantId': 'tenant',
                  'proposedPackageId': 'package',
                },
                'effectiveStatus': 'EXPIRED',
                'proposedPackageName': 'Đối tác năm',
              },
            ],
            'page': 1,
            'total': 1,
          },
        );
    final result = await repository.invitations('company', 1);
    expect(result.items.single['effectiveStatus'], 'EXPIRED');
    final invitation = result.items.single['invitation'] as Map;
    expect(invitation['tenantName'], 'Hòa Bình');
    expect(invitation['proposedPackageName'], 'Đối tác năm');
    expect(invitation['proposedPackageId'], 'package');
  });
}
