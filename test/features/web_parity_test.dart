import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/public_profile_settings.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/invoice_history_cubit.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/transaction_history.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

class _Attempts implements PaymentAttemptStore {
  @override
  Future<void> remove(String accountId, String invoiceId) async {}
  @override
  Future<Json?> read(String accountId, String invoiceId) async => null;
  @override
  Future<void> write(String accountId, String invoiceId, Json attempt) async {}
}

const _billing = '/billing-payment/api/billing';
const _b2b = '/b2b-networking/api/companies/company/b2b';

void main() {
  late FakeHttpAdapter adapter;
  late ApiClient api;

  setUp(() {
    adapter = FakeHttpAdapter({});
    api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = adapter)
      ..tokens = _Tokens();
  });

  test('public profile choices are saved with the company version', () async {
    adapter.routes['PUT /company-membership/api/companies/company/public-profile-settings'] = (_) =>
        (200, {});
    await CompanyRepository(api).savePublicSettings('company', {
      'showDescription': true,
      'showFoundedDate': false,
      'showEmail': true,
      'showPhone': false,
      'showAddress': false,
      'showRepresentative': true,
    }, 7);
    final body =
        adapter
                .callsTo('PUT /company-membership/api/companies/company/public-profile-settings')
                .single
                .body
            as Map;
    expect(body['version'], 7);
    expect(body['showEmail'], isTrue);
    expect(body['showRepresentative'], isTrue);
  });

  testWidgets('a field without data cannot be published and only changes are saved', (
    tester,
  ) async {
    Json? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PublicProfileSettings(
              company: const {
                'version': 3,
                'description': 'Sản xuất bao bì',
                'publicShowDescription': false,
                'email': '',
              },
              writable: true,
              onSave: (values) async {
                saved = values;
                return true;
              },
              onPreview: () {},
            ),
          ),
        ),
      ),
    );
    final email = find.widgetWithText(SwitchListTile, 'Công khai email doanh nghiệp');
    expect(tester.widget<SwitchListTile>(email).onChanged, isNull);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Công khai giới thiệu'));
    await tester.pump();
    await tester.ensureVisible(find.text('Lưu thiết lập'));
    await tester.tap(find.text('Lưu thiết lập'));
    await tester.pumpAndSettle();
    expect(saved?['showDescription'], isTrue);
    expect(saved?['showEmail'], isFalse);
    expect(find.text('Đã lưu thiết lập công khai.'), findsOneWidget);
  });

  test('invoice history is scoped to the Company, filtered and named by association', () async {
    adapter.routes['GET $_billing/invoices'] = (_) => (
      200,
      {
        'items': [
          {
            'invoiceId': 'i1',
            'invoiceNumber': 'INV-1',
            'tenantId': 't1',
            'sourceType': 'EVENT_FEE',
            'status': 'PAID',
            'totalAmount': 250000,
          },
        ],
        'pageNumber': 1,
        'pageSize': 20,
        'total': 1,
      },
    );
    adapter.routes['GET /platform-tenant/api/associations/t1/colors'] = (_) =>
        (200, {'displayName': 'Hiệp hội Hòa Bình'});
    final page = await PaymentRepository(
      api,
      _Attempts(),
    ).invoices('company', 1, status: 'PAID', sourceType: 'EVENT_FEE');
    final query = adapter.callsTo('GET $_billing/invoices').single.query;
    expect(query['iamScopeType'], 'COMPANY');
    expect(query['iamScopeId'], 'company');
    expect(query['status'], 'PAID');
    expect(query['sourceType'], 'EVENT_FEE');
    expect(page.items.single['tenantName'], 'Hiệp hội Hòa Bình');
  });

  testWidgets('transaction history lists invoices and opens their details', (tester) async {
    adapter.routes['GET $_billing/invoices'] = (_) => (
      200,
      {
        'items': [
          {
            'invoiceId': 'i1',
            'invoiceNumber': 'INV-1',
            'tenantId': 't1',
            'sourceType': 'MEMBERSHIP_FEE',
            'status': 'ISSUED',
            'totalAmount': 1200000,
            'issuedAt': '2026-10-01T02:00:00Z',
          },
        ],
        'pageNumber': 1,
        'pageSize': 20,
        'total': 1,
      },
    );
    adapter.routes['GET /platform-tenant/api/associations/t1/colors'] = (_) =>
        (200, {'displayName': 'Hiệp hội Hòa Bình'});
    adapter.routes['GET $_billing/invoices/i1/checkout-summary'] = (_) =>
        (200, {'invoiceId': 'i1', 'status': 'ISSUED', 'totalAmount': 1200000, 'paidAmount': 0});
    adapter.routes['GET $_billing/invoices/i1/transactions'] = (_) =>
        (200, {'items': [], 'pageNumber': 1, 'pageSize': 20, 'total': 0});
    adapter.routes['GET $_billing/invoices/i1/receipts'] = (_) => (200, []);
    adapter.routes['GET $_billing/invoices/i1/payment-attempts'] = (_) => (
      200,
      [
        {
          'paymentIntentId': 'p1',
          'amount': 1200000,
          'status': 'CANCELLED',
          'createdAt': '2026-10-02T02:00:00Z',
        },
      ],
    );
    final repository = PaymentRepository(api, _Attempts());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepositoryProvider.value(
            value: repository,
            child: BlocProvider(
              create: (_) => InvoiceHistoryCubit(repository, 'company')..load(),
              child: const TransactionHistory(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('INV-1'), findsOneWidget);
    expect(find.text('Phí hội viên · Hiệp hội Hòa Bình'), findsOneWidget);
    await tester.tap(find.text('Xem chi tiết'));
    await tester.pumpAndSettle();
    expect(find.text('Giao dịch và biên nhận'), findsOneWidget);
    expect(find.text('Đã hủy'), findsOneWidget);
  });

  test('B2B introductions, activity and meeting changes use the Company scope', () async {
    adapter.routes['GET $_b2b/introductions'] = (_) =>
        (200, {'items': [], 'page': 1, 'pageSize': 20, 'totalCount': 0});
    adapter.routes['POST $_b2b/introductions'] = (_) => (200, {});
    adapter.routes['POST $_b2b/introductions/intro/accept'] = (_) => (200, {'status': 'ACCEPTED'});
    adapter.routes['GET $_b2b/interactions'] = (_) =>
        (200, {'items': [], 'page': 1, 'pageSize': 20, 'totalCount': 0});
    adapter.routes['GET $_b2b/meetings/m1/history'] = (_) => (
      200,
      {
        'items': [
          {'meetingHistoryId': 'h1', 'eventType': 'CREATED', 'occurredAt': '2026-10-01T02:00:00Z'},
        ],
      },
    );
    adapter.routes['POST $_b2b/meetings/m1/reschedule'] = (_) => (200, {});
    final repository = NetworkingRepository(api);

    await repository.introductions('company', 1, status: 'SENT');
    expect(adapter.callsTo('GET $_b2b/introductions').single.query['status'], 'SENT');
    await repository.sendIntroduction(
      'company',
      tenantId: 't1',
      fromCompanyId: 'company',
      toCompanyId: 'other',
      message: 'Hai bên cùng ngành bao bì',
    );
    expect(adapter.callsTo('POST $_b2b/introductions').single.body, {
      'tenantId': 't1',
      'fromCompanyId': 'company',
      'toCompanyId': 'other',
      'message': 'Hai bên cùng ngành bao bì',
    });
    expect((await repository.respondIntroduction('company', 'intro', true))['status'], 'ACCEPTED');
    await repository.interactions('company', 1);
    expect(adapter.callsTo('GET $_b2b/interactions'), hasLength(1));
    expect((await repository.meetingHistory('company', 'm1')).single['eventType'], 'CREATED');

    const meeting = Meeting(
      meetingId: 'm1',
      connectionId: 'c1',
      title: 'Gặp đối tác',
      meetingType: 'ONLINE',
      status: 'CONFIRMED',
      version: 4,
      createdByAccountId: 'account',
    );
    await repository.rescheduleMeeting(
      'company',
      meeting,
      DateTime.utc(2026, 11, 1, 2),
      DateTime.utc(2026, 11, 1, 3),
    );
    expect(adapter.callsTo('POST $_b2b/meetings/m1/reschedule').single.body, {
      'expectedVersion': 4,
      'startsAt': '2026-11-01T02:00:00.000Z',
      'endsAt': '2026-11-01T03:00:00.000Z',
    });
  });
}
