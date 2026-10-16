import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/company_repository.dart';
import '../../../support/presentation/support_pages.dart';

/// Platform standing of the signed-in owner's company. A suspended company keeps read access
/// (profile, memberships, invoices) while services refuse its business actions.
class CompanyStandingBuilder extends StatefulWidget {
  const CompanyStandingBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool suspended, String reason) builder;

  @override
  State<CompanyStandingBuilder> createState() => _CompanyStandingBuilderState();
}

class _CompanyStandingBuilderState extends State<CompanyStandingBuilder> {
  bool _suspended = false;
  String _reason = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final access = context.read<AuthBloc>().state.access;
    if (access is! ResolvedAccess || access.scopeType != 'COMPANY' || access.scopeId == null) {
      return;
    }
    try {
      final profile = await context.read<CompanyRepository>().profile(access.scopeId!);
      final company = jsonObject(profile['company']);
      if (!mounted) return;
      setState(() {
        _suspended = textOf(company, 'status') == 'SUSPENDED';
        _reason = textOf(company, 'statusReason');
      });
    } catch (_) {
      // Unknown standing: services still refuse suspended companies, so nothing is assumed here.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _suspended, _reason);
}

/// Explains a platform suspension; renders nothing for an active company.
class CompanySuspensionNotice extends StatelessWidget {
  const CompanySuspensionNotice({super.key});

  @override
  Widget build(BuildContext context) => CompanyStandingBuilder(
    builder: (context, suspended, reason) => suspended
        ? InlineAlert(
            tone: AlertTone.danger,
            message: suspensionMessage(reason),
            action: TextButton(
              onPressed: () => context.push(supportPath),
              child: const Text('Gửi yêu cầu hỗ trợ'),
            ),
          )
        : const SizedBox.shrink(),
  );
}

String suspensionMessage(String reason) =>
    'Doanh nghiệp đang bị quản trị nền tảng đình chỉ${reason.isEmpty ? '' : ' với lý do: $reason'}. '
    'Bạn vẫn xem được hồ sơ, hội viên và hóa đơn, nhưng chưa thể đăng bài, kết nối, tham gia sự kiện, '
    'dùng trợ lý AI, mua hoặc gia hạn gói. Bạn có thể gửi yêu cầu hỗ trợ tới quản trị nền tảng.';
