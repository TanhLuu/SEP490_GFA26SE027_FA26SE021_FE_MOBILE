import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_page.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_history.dart';

class Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-only';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  testWidgets('suspended member sees the reason and history without expanding technical records', (
    tester,
  ) async {
    final adapter = FakeHttpAdapter({
      'GET /company-membership/api/companies/company/memberships/member/history': (_) => (
        200,
        [
          {
            'eventType': 'SUSPENDED',
            'reason': 'Cần xác minh thông tin',
            'occurredAt': '2026-10-17T01:00:00Z',
          },
        ],
      ),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = Tokens();
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: MembershipRepository(api),
        child: const MaterialApp(
          home: Scaffold(
            body: MembershipHistory(companyId: 'company', membershipId: 'member', suspended: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lý do tạm ngưng và lịch sử'), findsOneWidget);
    expect(find.textContaining('Lý do: Cần xác minh thông tin'), findsOneWidget);
    expect(find.text('SUSPENDED'), findsNothing);
  });
  testWidgets('BO loads more associations and selects one without entering an ID', (tester) async {
    const company = '11111111-1111-4111-8111-111111111111';
    const tenant = '22222222-2222-4222-8222-222222222222';
    var calls = 0;
    final adapter = FakeHttpAdapter({
      'GET /company-membership/api/companies/$company/association-relationships': (_) => (
        200,
        [
          {'tenantId': company, 'membershipId': tenant, 'membershipStatus': 'ACTIVE'},
        ],
      ),
      'GET $associationDirectoryApi': (_) {
        calls++;
        return (
          200,
          {
            'items': [
              {
                'tenantId': calls == 1 ? company : tenant,
                'displayName': calls == 1 ? 'First association' : 'Later association',
                'shortName': null,
              },
            ],
            'page': calls,
            'pageSize': 20,
            'totalCount': 21,
            'totalPages': 2,
          },
        );
      },
      'GET /company-membership/api/companies/$company/associations/$tenant/membership-options':
          (_) => (200, {'packages': [], 'benefits': [], 'requirements': []}),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = Tokens();
    final session = FakeSessionGateway();
    final auth = AuthBloc(session: session);
    auth.add(
      const AuthSessionEstablished(
        SessionContext(
          account: testAccount,
          access: ResolvedAccess(
            role: SystemRole.businessOwner,
            scopeType: 'COMPANY',
            scopeId: company,
          ),
        ),
      ),
    );
    await tester.pump();
    addTearDown(auth.close);
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: MembershipRepository(api),
        child: BlocProvider.value(
          value: auth,
          child: const MaterialApp(home: MembershipIntakePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('First association'), findsOneWidget);
    expect(find.text('Mã hiệp hội'), findsNothing);
    expect(find.text('Đang hoạt động'), findsOneWidget);
    expect(
      tester.widget<ListTile>(find.widgetWithText(ListTile, 'First association')).enabled,
      isFalse,
    );
    await tester.tap(find.text('Tải thêm hiệp hội'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Later association'));
    await tester.pumpAndSettle();
    expect(find.text('Hiệp hội đã chọn: Later association'), findsOneWidget);
    expect(find.text('Tạo yêu cầu gia nhập nháp'), findsOneWidget);
    expect(
      adapter.callsTo(
        'GET /company-membership/api/companies/$company/associations/$tenant/membership-options',
      ),
      hasLength(1),
    );
  });
}
