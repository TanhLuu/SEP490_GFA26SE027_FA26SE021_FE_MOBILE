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

class Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-only';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  testWidgets('BO loads more associations and selects one without entering an ID', (tester) async {
    const company = '11111111-1111-4111-8111-111111111111';
    const tenant = '22222222-2222-4222-8222-222222222222';
    var calls = 0;
    final adapter = FakeHttpAdapter({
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
