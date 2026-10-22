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
  test('ambiguous purchase failure retries with the same idempotency key', () async {
    var count = 0;
    adapter.routes['POST $base'] = (r) => ++count == 1
        ? (503, {'code': 'UNAVAILABLE'})
        : (200, {'invoiceProvisioningStatus': 'PROVISIONED'});
    await cubit.load();
    await cubit.purchase('version');
    expect(cubit.state.failure, isNotNull);
    await cubit.load();
    await cubit.purchase('version');
    final calls = adapter.callsTo('POST $base');
    expect(calls, hasLength(2));
    expect(calls[0].body, calls[1].body);
  });
  test('retry provisions an existing subscription without issuing another purchase', () async {
    terms = [
      {
        'subscription': {
          'subscriptionId': 'purchase',
          'status': 'PENDING',
          'billingInvoiceId': null,
        },
        'packageVersion': offer,
      },
    ];
    adapter.routes['POST $base/purchase/billing-invoice/retry'] = (r) {
      terms.first['subscription']['billingInvoiceId'] = 'invoice';
      return (200, {'invoiceProvisioningStatus': 'PROVISIONED'});
    };
    await cubit.load();
    await cubit.retry('purchase');
    expect(cubit.state.terms.single['subscription']['billingInvoiceId'], 'invoice');
    expect(adapter.callsTo('POST $base'), isEmpty);
    expect(adapter.callsTo('POST $base/purchase/billing-invoice/retry'), hasLength(1));
  });
  test('a prepaid future term prevents another purchase without a new API call', () async {
    terms = [
      {
        'subscription': {
          'subscriptionId': 'next',
          'status': 'PAID',
          'startsAt': '2099-01-01T00:00:00Z',
        },
        'packageVersion': offer,
      },
    ];
    await cubit.load();
    await cubit.purchase('different-version');
    expect(cubit.state.failure, isNull);
    expect(adapter.callsTo('POST $base'), isEmpty);
  });
}
