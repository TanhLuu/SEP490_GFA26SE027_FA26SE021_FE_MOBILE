import 'bloc/company_access_bloc.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/auth/access_context.dart';
import '../../../core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../domain/company_repository.dart';

/// Polls while awaiting review, then opens the directory only after IAM confirms the same Company.
class RegistrationApprovalProgress extends StatefulWidget {
  const RegistrationApprovalProgress({
    super.key,
    required this.status,
    required this.companyId,
    required this.repository,
    required this.reload,
    this.busy = false,
  });
  final String status, companyId;
  final CompanyRepository repository;
  final Future<void> Function() reload;
  final bool busy;
  @override
  State<RegistrationApprovalProgress> createState() => _RegistrationApprovalProgressState();
}

class _RegistrationApprovalProgressState extends State<RegistrationApprovalProgress>
    with WidgetsBindingObserver {
  Timer? timer;
  late final _access = CompanyAccessBloc(widget.repository);
  bool checking = false;
  bool operationalOnEntry = false;
  String message = '';
  String? approvedAccountId;
  ResolvedAccess? pendingAccess;
  bool get waiting =>
      !operationalOnEntry && const ['SUBMITTED', 'APPROVED'].contains(widget.status);

  @override
  void initState() {
    super.initState();
    operationalOnEntry = context.read<AuthBloc>().state.access is ResolvedAccess;
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 5), (_) => check());
    if (widget.status == 'APPROVED') WidgetsBinding.instance.addPostFrameCallback((_) => check());
  }

  @override
  void didUpdateWidget(RegistrationApprovalProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status && widget.status == 'APPROVED') {
      WidgetsBinding.instance.addPostFrameCallback((_) => check());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  Future<void> check() async {
    if (!mounted ||
        !waiting ||
        checking ||
        widget.busy ||
        ModalRoute.of(context)?.isCurrent == false ||
        (WidgetsBinding.instance.lifecycleState != null &&
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)) {
      return;
    }
    final auth = context.read<AuthBloc>();
    final account = auth.state.account;
    if (auth.state.status != AuthStatus.authenticated || account == null) return;
    checking = true;
    try {
      if (widget.status != 'APPROVED') {
        await widget.reload();
        return;
      }
      final access = await _access.ask(CompanyAccessCheckRequested());
      if (!mounted ||
          auth.state.status != AuthStatus.authenticated ||
          auth.state.account?.id != account.id) {
        return;
      }
      if (access != null &&
          widget.companyId.isNotEmpty &&
          access.scopeId?.toLowerCase() == widget.companyId.toLowerCase()) {
        approvedAccountId = account.id;
        pendingAccess = access;
        auth.add(
          AuthSessionEstablished(SessionContext(account: auth.state.account!, access: access)),
        );
      } else {
        setState(
          () => message =
              'Hồ sơ đã duyệt. Hệ thống đang hoàn tất quyền truy cập và sẽ tự mở danh sách hiệp hội.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'Chưa cập nhật được kết quả. Hệ thống sẽ tự kiểm tra lại khi kết nối ổn định.',
        );
      }
    } finally {
      checking = false;
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    _access.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listener: (context, state) {
      final latest = context.read<AuthBloc>().state;
      if (pendingAccess != null &&
          latest.status == AuthStatus.authenticated &&
          latest.account?.id == approvedAccountId &&
          identical(latest.access, pendingAccess)) {
        pendingAccess = null;
        context.go(intakePath);
      }
    },
    child: !waiting
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.isNotEmpty
                      ? message
                      : widget.status == 'APPROVED'
                      ? 'Hồ sơ đã duyệt. Đang mở danh sách hiệp hội…'
                      : 'Hệ thống tự cập nhật kết quả xét duyệt. Bạn không cần tải lại.',
                ),
                if (message.isNotEmpty)
                  TextButton(onPressed: () => check(), child: const Text('Kiểm tra lại')),
              ],
            ),
          ),
  );
}
