import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/app/widgets/business_route_paths.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/auth/session_token_manager.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/iam_paths.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/features/auth/data/iam_auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/presentation/auth_route_paths.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/auth/presentation/pages/access_state_pages.dart';
import 'package:bizconnect_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/continue_invoice_payment.dart';
import 'http_gateway.dart';

/// Real auth/payment composition; only platform secure storage and HTTP responses are substituted.
class TestApp {
  TestApp({this.checkout = false}) {
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('vn.bizconnect/login-device'),
      (call) async {
        if (call.method != 'metadata') throw StateError('Unexpected platform request');
        return {'name': 'Integration emulator', 'platform': 'Android'};
      },
    );
    api = ApiClient(
      baseUrl: 'https://gateway.integration.test',
      dio: Dio()..httpClientAdapter = gateway,
    );
    tokens = SessionTokenManager(
      storage: SecureSessionStorage(),
      clock: () => now,
      refresher: (token) => IamSessionGateway.refresh(api, token),
    );
    api.tokens = tokens;
    session = IamSessionGateway(api: api, tokens: tokens, access: IamAccessResolver(api));
    auth = AuthBloc(session: session);
    final refresh = ValueNotifier(auth.state);
    _refresh = refresh;
    _subscription = auth.stream.listen((state) => refresh.value = state);
    router = GoRouter(
      initialLocation: BusinessRoutePaths.home,
      refreshListenable: refresh,
      redirect: (_, state) => resolveRedirect(auth.state, state.uri.path),
      routes: [
        GoRoute(
          path: AuthRoutePaths.splash,
          builder: (_, _) => const Scaffold(body: Text('Restoring')),
        ),
        GoRoute(path: AuthRoutePaths.login, builder: (_, _) => const LoginPage()),
        GoRoute(
          path: AuthRoutePaths.mfa,
          builder: (_, _) => const Scaffold(body: Text('MFA challenge')),
        ),
        GoRoute(path: AuthRoutePaths.webOnly, builder: (_, _) => const WebOnlyAccessPage()),
        GoRoute(
          path: AuthRoutePaths.accessUnavailable,
          builder: (_, _) => const AccessContextUnavailablePage(),
        ),
        GoRoute(path: BusinessRoutePaths.home, builder: (_, _) => _Home(this)),
      ],
    );
  }

  final bool checkout;
  final gateway = HttpGateway();
  DateTime now = DateTime.utc(2026, 11, 22);
  late final ApiClient api;
  late final SessionTokenManager tokens;
  late final IamSessionGateway session;
  late final AuthBloc auth;
  late final GoRouter router;
  late final StreamSubscription<AuthState> _subscription;
  late final ValueNotifier<AuthState> _refresh;
  final invoiceUpdates = ValueNotifier(0);

  Map<String, Object?> tokenBody([String suffix = 'a']) => {
    'accessToken': 'access-$suffix',
    'refreshToken': 'refresh-$suffix',
    'tokenType': 'Bearer',
    'accessTokenExpiresAt': now.add(const Duration(minutes: 10)).toIso8601String(),
    'refreshTokenExpiresAt': now.add(const Duration(days: 1)).toIso8601String(),
    'sessionId': 'session-a',
  };
  static const profile = {
    'accountId': 'account-a',
    'email': 'owner@example.com',
    'displayName': 'Integration Owner',
    'status': 'ACTIVE',
    'phone': null,
    'emailVerifiedAt': '2026-01-01T00:00:00Z',
    'createdAt': '2026-01-01T00:00:00Z',
    'updatedAt': '2026-01-01T00:00:00Z',
  };
  void accountReplies({String? company = 'company-a', bool superAdmin = false}) {
    gateway.reply('GET', IamPaths.myAccount, profile);
    gateway.reply('GET', '${IamPaths.myPermissions}?scopeType=PLATFORM', {
      'scopeType': 'PLATFORM',
      'scopeId': null,
      'roles': superAdmin
          ? [
              {'type': 'SYSTEM', 'code': 'SUPER_ADMIN'},
            ]
          : [],
      'permissions': <String>[],
      'mfaVerified': superAdmin,
    });
    if (!superAdmin) {
      gateway.reply(
        'GET',
        IamPaths.myCompanyAccess,
        company == null
            ? null
            : {
                'scopeType': 'COMPANY',
                'scopeId': company,
                'roles': [
                  {'type': 'SYSTEM', 'code': 'BUSINESS_OWNER'},
                ],
                'permissions': <String>[],
                'mfaVerified': false,
              },
        status: company == null ? 204 : 200,
      );
    }
  }

  void loginReplies({String? company = 'company-a', bool superAdmin = false}) {
    gateway.reply('POST', IamPaths.login, tokenBody());
    accountReplies(company: company, superAdmin: superAdmin);
  }

  Widget widget() => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AuthRepository>.value(value: IamAuthRepository(api)),
      RepositoryProvider<SessionGateway>.value(value: session),
      RepositoryProvider<PaymentRepository>.value(
        value: ApiPaymentRepository(api, const SecurePaymentAttemptStore()),
      ),
    ],
    child: BlocProvider.value(
      value: auth,
      child: MaterialApp.router(routerConfig: router),
    ),
  );

  void dispose() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('vn.bizconnect/login-device'),
      null,
    );
    router.dispose();
    _subscription.cancel().ignore();
    _refresh.dispose();
    auth.close().ignore();
    tokens.dispose().ignore();
    invoiceUpdates.dispose();
    gateway.close();
  }
}

class _Home extends StatelessWidget {
  const _Home(this.app);
  final TestApp app;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    final access = state.access;
    return Scaffold(
      body: Column(
        children: [
          Text('Owner: ${state.account?.displayName}'),
          Text('Company: ${access is ResolvedAccess ? access.scopeId : null}'),
          FilledButton(
            onPressed: () => app.auth.add(const AuthLogoutRequested()),
            child: const Text('Logout'),
          ),
          if (app.checkout && access is ResolvedAccess && access.scopeId != null)
            ContinueInvoicePayment(
              invoiceId: 'invoice-a',
              companyId: access.scopeId!,
              onUpdated: () => app.invoiceUpdates.value++,
            ),
          ValueListenableBuilder(
            valueListenable: app.invoiceUpdates,
            builder: (_, value, _) => Text('Invoice updates: $value'),
          ),
        ],
      ),
    );
  }
}
