import 'dart:async';
import 'package:flutter/material.dart';
import '../core/auth/access_context.dart';
import '../features/notification/presentation/mobile_push_cubit.dart';
import '../features/notification/presentation/notification_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/session_gateway.dart';
import '../core/widgets/form_screen.dart';
import '../core/widgets/inline_alert.dart';
import '../features/account/domain/account_repository.dart';
import '../features/community/data/community_repository.dart';
import '../features/company/data/company_repository.dart';
import '../features/company/data/business_registration_repository.dart';
import '../features/membership/data/membership_repository.dart';
import '../features/event/data/event_repository.dart';
import '../features/networking/data/networking_repository.dart';
import '../features/notification/data/notification_repository.dart';
import '../features/payment/data/payment_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/support/data/support_repository.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget. Dependencies are injected so tests can substitute fakes for IAM.
class BizConnectApp extends StatefulWidget {
  const BizConnectApp({
    super.key,
    required this.authRepository,
    required this.accountRepository,
    required this.session,
    this.companyRepository,
    this.membershipRepository,
    this.paymentRepository,
    this.communityRepository,
    this.eventRepository,
    this.networkingRepository,
    this.notificationRepository,
    this.mobilePush,
  });

  final AuthRepository authRepository;
  final AccountRepository accountRepository;
  final SessionGateway session;
  final CompanyRepository? companyRepository;
  final MembershipRepository? membershipRepository;
  final PaymentRepository? paymentRepository;
  final CommunityRepository? communityRepository;
  final EventRepository? eventRepository;
  final NetworkingRepository? networkingRepository;
  final NotificationRepository? notificationRepository;
  final MobilePushCubit? mobilePush;

  @override
  State<BizConnectApp> createState() => _BizConnectAppState();
}

class _BizConnectAppState extends State<BizConnectApp> with WidgetsBindingObserver {
  late final AuthBloc _authBloc = AuthBloc(
    session: widget.session,
    beforeSignOut: widget.mobilePush?.beforeSignOut,
  )..add(const AuthStarted());
  late final GoRouter _router = createAppRouter(_authBloc);

  StreamSubscription<AuthState>? _pushAuth;
  StreamSubscription<dynamic>? _pushOpens;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pushAuth = _authBloc.stream.listen((state) {
      final push = widget.mobilePush;
      if (push == null) return;
      if (state.status == AuthStatus.authenticated &&
          state.account != null &&
          state.access is ResolvedAccess &&
          (state.access as ResolvedAccess).role == SystemRole.businessOwner) {
        unawaited(push.bind(state.account!.id));
      } else if (state.status != AuthStatus.unknown) {
        unawaited(push.signedOut());
      }
    });
    _pushOpens = widget.mobilePush?.opens.listen((notification) {
      if (_authBloc.state.access case ResolvedAccess(role: SystemRole.businessOwner)) {
        _router.go(
          notification == null
              ? notificationsPath
              : notificationTarget(notification) ?? notificationsPath,
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.mobilePush?.resume());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pushAuth?.cancel();
    _pushOpens?.cancel();
    widget.mobilePush?.close();
    _router.dispose();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<AccountRepository>.value(value: widget.accountRepository),
        RepositoryProvider<SessionGateway>.value(value: widget.session),
        if (widget.companyRepository != null)
          RepositoryProvider<CompanyRepository>.value(value: widget.companyRepository!),
        if (widget.companyRepository != null)
          RepositoryProvider<BusinessRegistrationRepository>(
            create: (_) => BusinessRegistrationRepository(widget.companyRepository!.api),
          ),
        if (widget.companyRepository != null)
          RepositoryProvider<SupportRepository>(
            create: (_) => SupportRepository(widget.companyRepository!.api),
          ),
        if (widget.membershipRepository != null)
          RepositoryProvider<MembershipRepository>.value(value: widget.membershipRepository!),
        if (widget.paymentRepository != null)
          RepositoryProvider<PaymentRepository>.value(value: widget.paymentRepository!),
        if (widget.communityRepository != null)
          RepositoryProvider<CommunityRepository>.value(value: widget.communityRepository!),
        if (widget.eventRepository != null)
          RepositoryProvider<EventRepository>.value(value: widget.eventRepository!),
        if (widget.networkingRepository != null)
          RepositoryProvider<NetworkingRepository>.value(value: widget.networkingRepository!),
        if (widget.notificationRepository != null)
          RepositoryProvider<NotificationRepository>.value(value: widget.notificationRepository!),
      ],
      child: BlocProvider<AuthBloc>.value(
        value: _authBloc,
        child: MaterialApp.router(
          title: 'BizConnect',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          routerConfig: _router,
          builder: (context, child) => widget.mobilePush == null
              ? child!
              : BlocProvider<MobilePushCubit>.value(value: widget.mobilePush!, child: child!),
        ),
      ),
    );
  }
}

/// Shown instead of the app when the API Gateway origin is missing or unsafe for this build.
class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BizConnect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const FormScreen(
        title: 'Thiếu cấu hình ứng dụng',
        child: InlineAlert(
          tone: AlertTone.danger,
          message: 'Ứng dụng chưa được cấu hình địa chỉ máy chủ. Vui lòng liên hệ nhóm phát triển.',
        ),
      ),
    );
  }
}
