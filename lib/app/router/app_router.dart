import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_route_paths.dart';
import '../../features/account/presentation/pages/account_home_page.dart';
import '../../features/auth/presentation/auth_route_paths.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/mfa_page.dart';
import '../../features/auth/presentation/pages/password_recovery_pages.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/verify_email_page.dart';

/// Pure navigation guard for the three foundational states. Route guards shape UX only; IAM and
/// backend services enforce authorization on every request.
String? resolveRedirect(AuthStatus status, String location) {
  switch (status) {
    case AuthStatus.unknown:
      return location == AuthRoutePaths.splash ? null : AuthRoutePaths.splash;
    case AuthStatus.unauthenticated:
      return AuthRoutePaths.signedOut.contains(location) ? null : AuthRoutePaths.login;
    case AuthStatus.mfaChallenge:
      return location == AuthRoutePaths.mfa ? null : AuthRoutePaths.mfa;
    case AuthStatus.authenticated:
      return location == AccountRoutePaths.home ? null : AccountRoutePaths.home;
  }
}

GoRouter createAppRouter(AuthBloc authBloc) {
  return GoRouter(
    initialLocation: AuthRoutePaths.splash,
    refreshListenable: _StreamListenable(authBloc.stream),
    redirect: (context, state) => resolveRedirect(authBloc.state.status, state.matchedLocation),
    routes: [
      GoRoute(path: AuthRoutePaths.splash, builder: (_, _) => const SplashPage()),
      GoRoute(
        path: AuthRoutePaths.login,
        builder: (_, state) =>
            LoginPage(notice: state.extra is LoginNotice ? state.extra as LoginNotice : null),
      ),
      GoRoute(path: AuthRoutePaths.mfa, builder: (_, _) => const MfaPage()),
      GoRoute(path: AuthRoutePaths.register, builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: AuthRoutePaths.verifyEmail,
        builder: (_, state) =>
            VerifyEmailPage(email: state.extra is String ? state.extra as String : null),
      ),
      GoRoute(path: AuthRoutePaths.forgotPassword, builder: (_, _) => const ForgotPasswordPage()),
      GoRoute(path: AuthRoutePaths.resetPassword, builder: (_, _) => const ResetPasswordPage()),
      GoRoute(path: AccountRoutePaths.home, builder: (_, _) => const AccountHomePage()),
    ],
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
