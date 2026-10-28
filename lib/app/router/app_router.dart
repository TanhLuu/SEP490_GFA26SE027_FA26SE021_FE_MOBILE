import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/access_context.dart';
import '../../features/account/presentation/account_route_paths.dart';
import '../../features/account/presentation/pages/account_page.dart';
import '../../features/account/presentation/pages/change_password_page.dart';
import '../../features/account/presentation/pages/devices_page.dart';
import '../../features/account/presentation/pages/edit_profile_page.dart';
import '../../features/account/presentation/pages/sessions_page.dart';
import '../../features/account/presentation/pages/two_factor_page.dart';
import '../../features/auth/presentation/auth_route_paths.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/access_state_pages.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/mfa_page.dart';
import '../../features/auth/presentation/pages/password_recovery_pages.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/verify_email_page.dart';
import '../../features/welcome/presentation/pages/welcome_page.dart';
import '../../features/welcome/presentation/welcome_route_paths.dart';
import '../../features/community/presentation/community_routes.dart';
import '../../features/company/presentation/company_routes.dart';
import '../../features/company/presentation/pages/company_access_page.dart';
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/networking/presentation/networking_routes.dart';
import '../../features/notification/presentation/notification_routes.dart';
import '../../features/payment/presentation/payment_routes.dart';
import '../../features/support/presentation/support_pages.dart';
import 'business_shell.dart';

/// Where an authenticated account may be, decided only from the IAM-resolved access context.
/// BUSINESS_OWNER → Business shell; SUPER_ADMIN / ASSOCIATION_ADMIN → Web-only notice;
/// unresolved (current Backend discovery gap) → neutral access-unavailable screen. Never guessed.
Set<String> _authenticatedLocations(AccessContext? access) => switch (access) {
  ResolvedAccess(role: SystemRole.businessOwner) => BusinessRoutePaths.all,
  ResolvedAccess() => const {AuthRoutePaths.webOnly},
  UnresolvedAccess() || null => const {AuthRoutePaths.accessUnavailable},
};

/// Pure navigation policy for every auth state. Route guards shape UX only; IAM and backend
/// services enforce authorization on every request.
String? resolveRedirect(AuthState state, String location) {
  // Public reset links must survive session restoration and never grant application access.
  if (location == AuthRoutePaths.resetPassword) return null;
  switch (state.status) {
    case AuthStatus.unknown:
      return location == AuthRoutePaths.splash ? null : AuthRoutePaths.splash;
    case AuthStatus.unauthenticated:
      if (location == WelcomeRoutePaths.welcome || AuthRoutePaths.signedOut.contains(location)) {
        return null;
      }
      // Fresh start → welcome. Signing out, an expired session or leaving the MFA step returns to
      // login, where the notice / next attempt belongs.
      final backToLogin = state.notice != null || location == AuthRoutePaths.mfa;
      return backToLogin ? AuthRoutePaths.login : WelcomeRoutePaths.welcome;
    case AuthStatus.mfaChallenge:
      return location == AuthRoutePaths.mfa ? null : AuthRoutePaths.mfa;
    case AuthStatus.authenticated:
      // Account self-service is account-level: reachable whatever the access context.
      if (AccountRoutePaths.contains(location)) return null;
      if (location == AuthRoutePaths.verifyEmail && state.account?.emailVerifiedAt == null) {
        return null;
      }
      if (location == companyAccessPath && state.access is UnresolvedAccess) return null;
      // IAM onboarding identity opens only the applicant workflow, never operational COMPANY pages.
      if (state.access is UnresolvedAccess && state.account?.onboardingRole == 'BUSINESS_OWNER') {
        return isBusinessRegistrationLocation(location) ? null : businessRegistrationsPath;
      }
      if (state.access is UnresolvedAccess &&
          state.account?.onboardingRole == 'ASSOCIATION_ADMIN') {
        return location == AuthRoutePaths.webOnly ? null : AuthRoutePaths.webOnly;
      }
      if (state.access case ResolvedAccess(
        role: SystemRole.businessOwner,
        scopeType: 'COMPANY',
        scopeId: final String id,
      )) {
        if (id.isNotEmpty &&
            (location == companyPath ||
                location == companyVerificationPath ||
                isBusinessRegistrationLocation(location) ||
                location == membershipsPath ||
                location.startsWith('$membershipsPath/') ||
                location == paymentsPath ||
                location.startsWith('$paymentsPath/') ||
                location == supportPath ||
                location.startsWith('$supportPath/') ||
                isCommunityLocation(location) ||
                isNetworkingLocation(location))) {
          return null;
        }
      }
      final allowed = _authenticatedLocations(state.access);
      return allowed.contains(location) ? null : allowed.first;
  }
}

GoRouter createAppRouter(AuthBloc authBloc) {
  return GoRouter(
    initialLocation: AuthRoutePaths.splash,
    refreshListenable: _StreamListenable(authBloc.stream),
    redirect: (context, state) => resolveRedirect(authBloc.state, state.matchedLocation),
    routes: [
      GoRoute(path: AuthRoutePaths.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: WelcomeRoutePaths.welcome, builder: (_, _) => const WelcomePage()),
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
      GoRoute(
        path: AuthRoutePaths.resetPassword,
        builder: (_, state) {
          final tokens = state.uri.queryParametersAll['token'];
          return ResetPasswordPage(
            key: ValueKey(state.uri),
            token: tokens != null && tokens.length == 1 ? tokens.single : null,
          );
        },
      ),
      GoRoute(path: AuthRoutePaths.webOnly, builder: (_, _) => const WebOnlyAccessPage()),
      GoRoute(
        path: AuthRoutePaths.accessUnavailable,
        builder: (_, _) => const AccessContextUnavailablePage(),
      ),
      GoRoute(path: companyAccessPath, builder: (_, _) => const CompanyAccessPage()),
      ...businessRegistrationRoutes(),
      ShellRoute(
        builder: (_, state, child) => BusinessShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: BusinessRoutePaths.home, builder: (_, _) => const BusinessHomePage()),
          GoRoute(path: BusinessRoutePaths.account, builder: (_, _) => const AccountPage()),
          GoRoute(path: AccountRoutePaths.profile, builder: (_, _) => const EditProfilePage()),
          GoRoute(path: AccountRoutePaths.password, builder: (_, _) => const ChangePasswordPage()),
          GoRoute(path: AccountRoutePaths.sessions, builder: (_, _) => const SessionsPage()),
          GoRoute(path: AccountRoutePaths.devices, builder: (_, _) => const DevicesPage()),
          GoRoute(path: AccountRoutePaths.twoFactor, builder: (_, _) => const TwoFactorPage()),
          ...companyRoutes(),
          ...membershipRoutes(),
          ...paymentRoutes(),
          ...communityRoutes(),
          ...networkingRoutes(),
          ...notificationRoutes(),
          ...supportRoutes(),
        ],
      ),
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
