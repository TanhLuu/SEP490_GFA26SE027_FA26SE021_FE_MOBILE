import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_package_panel.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  const base = '/company-membership/api/companies/company/memberships/member/package-subscriptions';
  late FakeHttpAdapter adapter;
  late PackagePurchaseCubit cubit;
  var terms = <Map<String, dynamic>>[];
  final offer = <String, dynamic>{
    'packageId': 'package',
    'currentVersionId': 'version',
    'name': 'Gói năm',
    'price': 1200000,
    'billingCycle': 'YEARLY',
  };
  setUp(() {
    terms = [];
    adapter = FakeHttpAdapter({
      'GET /company-membership/api/companies/company/associations/tenant/membership-options': (_) =>
          (
            200,
            {
              'packages': [offer],
            },
          ),
      'GET $base': (_) => (200, terms),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = _Tokens();
    cubit = PackagePurchaseCubit(MembershipRepository(api), 'company', {
      'membershipId': 'member',
      'tenantId': 'tenant',
      'status': 'PENDING_FEE',
    });
  });
  tearDown(() => cubit.close());
  test(
    'purchase sends only immutable version and request ID and reloads the pending invoice',
    () async {
      adapter.routes['POST $base'] = (r) {
        final body = r.body as Map;
        expect(body.keys.toSet(), {'packageVersionId', 'clientRequestId'});
        expect(body['packageVersionId'], 'version');
        expect(body['clientRequestId'], isNotEmpty);
        terms = [
          {
            'subscription': {
              'subscriptionId': 'purchase',
              'status': 'PENDING',
              'billingInvoiceId': 'invoice',
            },
            'packageVersion': offer,
          },
        ];
        return (200, {'purchase': terms.first, 'invoiceProvisioningStatus': 'PROVISIONED'});
      };
      await cubit.load();
      await cubit.purchase('version');
      expect(cubit.state.failure, isNull);
      expect(cubit.state.terms.single['subscription']['billingInvoiceId'], 'invoice');
      expect(adapter.callsTo('POST $base'), hasLength(1));
    },
  );
  test(
    'membership invitation has no package suggestion and acceptance only submits a join request',
    () async {
      const invitations = '/company-membership/api/companies/company/membership-invitations';
      adapter.routes['GET $invitations'] = (_) => (
        200,
        {
          'items': [
            {
              'invitation': {'invitationId': 'invite', 'companyId': 'company', 'status': 'PENDING'},
              'effectiveStatus': 'PENDING',
              'companyName': 'Doanh nghiệp',
            },
          ],
          'page': 1,
          'total': 1,
        },
      );
      adapter.routes['POST $invitations/invite/accept'] = (request) {
        expect(request.body, isEmpty);
        return (
          200,
          {
            'application': {
              'application': {'status': 'SUBMITTED'},
            },
          },
        );
      };
      final api = ApiClient(
        baseUrl: 'https://gateway.invalid',
        dio: Dio()..httpClientAdapter = adapter,
      )..tokens = _Tokens();
      final repository = MembershipRepository(api);
      final page = await repository.invitations('company', 1);
      final invitation = page.items.single['invitation'] as Map<String, dynamic>;
      expect(invitation.containsKey('proposedPackageName'), isFalse);
      expect(invitation.containsKey('proposedPackageId'), isFalse);
      final response = await repository.respondInvitation('company', 'invite', true);
      expect(response['application']['application']['status'], 'SUBMITTED');
      expect(
        adapter.callsTo(
          'GET /company-membership/api/companies/company/associations/tenant/membership-options',
        ),
        isEmpty,
      );
    },
  );
}
