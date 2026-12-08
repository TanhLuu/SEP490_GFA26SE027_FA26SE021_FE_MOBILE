import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import '../core/auth/access_context.dart';
import '../core/platform/payment_return_bridge.dart';
import '../features/payment/payment_api.dart' show paymentsPath;
import '../features/notification/presentation/bloc/mobile_push_bloc.dart';
import '../features/notification/presentation/notification_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/session_gateway.dart';
import '../core/widgets/form_screen.dart';
import '../core/widgets/inline_alert.dart';
import '../features/account/domain/account_repository.dart';
import '../features/ai_assistant/domain/assistant_repository.dart';
import '../features/community/domain/community_repository.dart';
import '../features/company/domain/company_repository.dart';
import '../features/company/domain/business_registration_repository.dart';
import '../features/company/domain/verification_repository.dart';
import '../features/membership/domain/membership_repository.dart';
import '../features/event/domain/event_repository.dart';
import '../features/networking/domain/networking_repository.dart';
import '../features/notification/domain/notification_repository.dart';
import '../features/payment/domain/payment_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/support/domain/support_repository.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/appearance.dart';

/// Root widget. Dependencies are injected so tests can substitute fakes for IAM.
class BizConnectApp extends StatefulWidget {
  const BizConnectApp({
    super.key,
    required this.authRepository,
    required this.accountRepository,
    required this.session,
    this.companyRepository,
    this.businessRegistrationRepository,
    this.verificationRepository,
    this.supportRepository,
    this.membershipRepository,
    this.paymentRepository,
    this.communityRepository,
    this.eventRepository,
    this.networkingRepository,
    this.notificationRepository,
    this.assistantRepository,
    this.mobilePush,
    this.appearance,
  });

  final AuthRepository authRepository;
  final AccountRepository accountRepository;
  final SessionGateway session;
  final CompanyRepository? companyRepository;
  final BusinessRegistrationRepository? businessRegistrationRepository;
  final VerificationRepository? verificationRepository;
  final SupportRepository? supportRepository;
  final MembershipRepository? membershipRepository;
  final PaymentRepository? paymentRepository;
  final CommunityRepository? communityRepository;
  final EventRepository? eventRepository;
  final NetworkingRepository? networkingRepository;
  final NotificationRepository? notificationRepository;
  final AssistantRepository? assistantRepository;
  final MobilePushBloc? mobilePush;

  /// Light/dark choice; tests leave it out and get the system setting, without storage.
  final AppearanceController? appearance;

  @override
  State<BizConnectApp> createState() => _BizConnectAppState();
}

class _BizConnectAppState extends State<BizConnectApp> with WidgetsBindingObserver {
  late final AuthBloc _authBloc = AuthBloc(
    session: widget.session,
    beforeSignOut: widget.mobilePush == null
        ? null
        : ({required bool allDevices}) =>
              widget.mobilePush!.ask(MobilePushBeforeSignOutRequested(allDevices: allDevices)),
  )..add(const AuthStarted());
  late final GoRouter _router = createAppRouter(_authBloc);

  StreamSubscription<AuthState>? _pushAuth;
  final _paymentReturn = PaymentReturnBridge();
  StreamSubscription<PaymentReturn>? _paymentReturns;
  PaymentReturn? _pendingPaymentReturn;
  String? _catalogAccount;
  StreamSubscription<dynamic>? _pushOpens;
  late final AppearanceController _appearance = widget.appearance ?? AppearanceController();
  Brightness? _builtBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appearance.addListener(_restyle);
    _pushAuth = _authBloc.stream.listen((state) {
      _resumePendingPayment(state);
      final account = state.status == AuthStatus.authenticated ? state.account?.id : null;
      if (_catalogAccount != account) {
        widget.networkingRepository?.clearProductCategoryCache();
        _catalogAccount = account;
      }
      final push = widget.mobilePush;
      if (push == null) return;
      if (state.status == AuthStatus.authenticated &&
          state.account != null &&
          state.access is ResolvedAccess &&
          (state.access as ResolvedAccess).role == SystemRole.businessOwner) {
        push.add(MobilePushBindRequested(state.account!.id));
      } else if (state.status != AuthStatus.unknown) {
        push.add(const MobilePushSignedOutRequested());
      }
    });
    _pushOpens = widget.mobilePush?.opens.listen((notification) {
      if (_authBloc.state.access case ResolvedAccess(role: SystemRole.businessOwner)) {
        final target = notification == null ? null : notificationTarget(notification);
        // The inbox stays underneath the opened item, so Back returns to it instead of leaving.
        _router.go(notificationsPath);
        if (target != null && target != notificationsPath) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _router.push(target));
        }
      }
    });
    _paymentReturns = _paymentReturn.returns.listen((result) {
      _pendingPaymentReturn = result;
      _resumePendingPayment(_authBloc.state);
    });
    unawaited(_paymentReturn.start());
  }

  void _resumePendingPayment(AuthState state) {
    final pending = _pendingPaymentReturn;
    final payments = widget.paymentRepository;
    if (pending == null || payments == null || state.status != AuthStatus.authenticated) return;
    if (state.access case ResolvedAccess(
      role: SystemRole.businessOwner,
      scopeType: 'COMPANY',
      scopeId: final String company,
    )) {
      _pendingPaymentReturn = null;
      final account = state.account?.id;
      unawaited(() async {
        try {
          await payments.refresh(company, pending.intentId);
        } catch (_) {
          /* The normal payment screen retains its retry and authoritative status. */
        }
        if (mounted && _authBloc.state.account?.id == account && pending.coldStart) {
          _router.go(paymentsPath);
        }
      }());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.mobilePush?.add(const MobilePushResumeRequested());
    }
  }

  @override
  void didChangePlatformBrightness() => _restyle();

  /// Colors are read while building, so a palette change rebuilds every element in place (state,
  /// scroll positions and the navigation stack are kept).
  void _restyle() {
    if (!mounted) return;
    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
    setState(() {});
  }

  Brightness _brightness() => switch (_appearance.value) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };

  @override
  void dispose() {
    _appearance.removeListener(_restyle);
    WidgetsBinding.instance.removeObserver(this);
    _pushAuth?.cancel();
    _pushOpens?.cancel();
    _paymentReturns?.cancel();
    _paymentReturn.dispose();
    widget.mobilePush?.close();
    _router.dispose();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _brightness();
    // Built before any page so the pages below read the new palette.
    final theme = AppTheme.forBrightness(brightness);
    _builtBrightness = brightness;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<AccountRepository>.value(value: widget.accountRepository),
        RepositoryProvider<SessionGateway>.value(value: widget.session),
        if (widget.companyRepository != null)
          RepositoryProvider<CompanyRepository>.value(value: widget.companyRepository!),
        if (widget.verificationRepository != null)
          RepositoryProvider<VerificationRepository>.value(value: widget.verificationRepository!),
        if (widget.businessRegistrationRepository != null)
          RepositoryProvider<BusinessRegistrationRepository>.value(
            value: widget.businessRegistrationRepository!,
          ),
        if (widget.supportRepository != null)
          RepositoryProvider<SupportRepository>.value(value: widget.supportRepository!),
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
        if (widget.assistantRepository != null)
          RepositoryProvider<AssistantRepository>.value(value: widget.assistantRepository!),
      ],
      child: BlocProvider<AuthBloc>.value(
        value: _authBloc,
        child: AppearanceScope(
          controller: _appearance,
          child: MaterialApp.router(
            title: 'BizConnect',
            debugShowCheckedModeBanner: false,
            // Vietnamese system widgets: calendars, time pickers, copy/paste menus, tooltips.
            locale: const Locale('vi'),
            supportedLocales: const [Locale('vi'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: theme,
            // Pages read the palette directly, so a light/dark switch is one full rebuild; the
            // default 200 ms theme tween would rebuild every page on each of its frames (jank).
            themeAnimationDuration: Duration.zero,
            routerConfig: _router,
            builder: (context, child) {
              final page = AnnotatedRegion<SystemUiOverlayStyle>(
                value: _builtBrightness == Brightness.dark
                    ? SystemUiOverlayStyle.light.copyWith(
                        statusBarColor: Colors.transparent,
                        systemNavigationBarColor: AppColors.surface,
                        systemNavigationBarIconBrightness: Brightness.light,
                      )
                    : SystemUiOverlayStyle.dark.copyWith(
                        statusBarColor: Colors.transparent,
                        systemNavigationBarColor: AppColors.surface,
                        systemNavigationBarIconBrightness: Brightness.dark,
                      ),
                child: child!,
              );
              return widget.mobilePush == null
                  ? page
                  : BlocProvider<MobilePushBloc>.value(value: widget.mobilePush!, child: page);
            },
          ),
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
