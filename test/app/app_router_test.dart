import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('navigation policy covers every auth state and access context', () {
    AuthState signedIn(AccessContext access) =>
        AuthState.authenticated(SessionContext(account: testAccount, access: access));

    // Not yet known / signed out / challenged.
    expect(resolveRedirect(const AuthState.unknown(), '/home'), '/');
    // Fresh start lands on Welcome; signed-out notices and a left MFA step return to login.
    expect(resolveRedirect(const AuthState.unauthenticated(), '/'), '/welcome');
    expect(resolveRedirect(const AuthState.unauthenticated(), '/home'), '/welcome');
    expect(resolveRedirect(const AuthState.unauthenticated(), '/welcome'), isNull);
    expect(resolveRedirect(const AuthState.unauthenticated(), '/register'), isNull);
    expect(
      resolveRedirect(const AuthState.unauthenticated(SignedOutNotice.signedOut), '/home'),
      '/login',
    );
    expect(resolveRedirect(const AuthState.unauthenticated(), '/login/mfa'), '/login');
    expect(resolveRedirect(AuthState.mfaChallenge(testChallenge()), '/home'), '/login/mfa');

    // Authenticated: the business area only for a resolved BUSINESS_OWNER.
    final owner = signedIn(resolvedAccess(SystemRole.businessOwner));
    expect(resolveRedirect(owner, '/welcome'), '/home');
    expect(resolveRedirect(owner, '/login'), '/home');
    expect(resolveRedirect(owner, '/account'), isNull);
    expect(resolveRedirect(owner, '/web-only'), '/home');

    for (final role in [SystemRole.superAdmin, SystemRole.associationAdmin]) {
      expect(resolveRedirect(signedIn(resolvedAccess(role)), '/home'), '/web-only');
    }

    final unresolved = signedIn(const UnresolvedAccess());
    expect(resolveRedirect(unresolved, '/home'), '/access-unavailable');
    expect(resolveRedirect(unresolved, '/web-only'), '/access-unavailable');
  });
}
