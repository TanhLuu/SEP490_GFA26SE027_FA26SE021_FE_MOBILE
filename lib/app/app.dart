import 'package:flutter/material.dart';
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

  @override
  State<BizConnectApp> createState() => _BizConnectAppState();
}

class _BizConnectAppState extends State<BizConnectApp> {
  late final AuthBloc _authBloc = AuthBloc(session: widget.session)..add(const AuthStarted());
  late final GoRouter _router = createAppRouter(_authBloc);

  @override
  void dispose() {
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
