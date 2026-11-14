import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/auth/presentation/auth_route_paths.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import '../support/fakes.dart';

void main() {
  test('MOB-ACCESS-001 [N] Business session can open support', () {
    expect(resolveRedirect(AuthState.authenticated(businessSession), '/support'), isNull);
  });
  test('Business session can open the pages under "Hôm nay"', () {
    expect(resolveRedirect(AuthState.authenticated(businessSession), '/home/notices'), isNull);
  });
  test('MOB-ACCESS-002 [A] SA session is routed to Web-only notice', () {
    final session = SessionContext(
      account: businessSession.account,
      access: const ResolvedAccess(role: SystemRole.superAdmin, scopeType: 'PLATFORM'),
    );
    expect(resolveRedirect(AuthState.authenticated(session), '/support'), AuthRoutePaths.webOnly);
  });
  test('MOB-ACCESS-003 [A] AA session is routed to Web-only notice', () {
    final session = SessionContext(
      account: businessSession.account,
      access: const ResolvedAccess(
        role: SystemRole.associationAdmin,
        scopeType: 'TENANT',
        scopeId: 'tenant-a',
      ),
    );
    expect(resolveRedirect(AuthState.authenticated(session), '/support'), AuthRoutePaths.webOnly);
  });
  test(
    'MOB-ACCESS-004 [A] CUSTOM role named BUSINESS_OWNER does not establish company authority',
    () {
      expect(
        accessContextFromCompanyAccess({
          'scopeType': 'COMPANY',
          'scopeId': 'company-a',
          'roles': [
            {'code': 'BUSINESS_OWNER', 'type': 'CUSTOM'},
          ],
        }),
        isA<UnresolvedAccess>(),
      );
    },
  );
}
