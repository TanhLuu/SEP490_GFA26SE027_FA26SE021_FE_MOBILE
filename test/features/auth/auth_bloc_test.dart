import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSessionGateway session;

  setUp(() => session = FakeSessionGateway());

  blocTest<AuthBloc, AuthState>(
    'restores a stored session on start, then signs out through the gateway',
    build: () => AuthBloc(
      session: session
        ..restored = SessionContext(
          account: testAccount,
          access: resolvedAccess(SystemRole.businessOwner),
        ),
    ),
    act: (bloc) async {
      bloc.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const AuthLogoutRequested());
    },
    expect: () => [
      isA<AuthState>()
          .having((s) => s.status, 'status', AuthStatus.authenticated)
          .having((s) => (s.access as ResolvedAccess).role, 'role', SystemRole.businessOwner),
      isA<AuthState>()
          .having((s) => s.status, 'status', AuthStatus.unauthenticated)
          .having((s) => s.notice, 'notice', SignedOutNotice.signedOut),
    ],
    verify: (_) => expect(session.logoutCalls, 1),
  );

  blocTest<AuthBloc, AuthState>(
    'moves an authenticated user to login with a session-expired notice when auth is lost',
    build: () => AuthBloc(session: session),
    seed: () => AuthState.authenticated(
      const SessionContext(account: testAccount, access: UnresolvedAccess()),
    ),
    act: (_) => session.loseAuthentication(),
    expect: () => [
      isA<AuthState>()
          .having((s) => s.status, 'status', AuthStatus.unauthenticated)
          .having((s) => s.notice, 'notice', SignedOutNotice.sessionExpired),
    ],
  );
}
