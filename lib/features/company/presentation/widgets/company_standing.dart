import '../../../../core/bloc/load_bloc.dart';
import '../bloc/company_standing_bloc.dart';
import '../../domain/company_standing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/access_context.dart';

import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/company_repository.dart';
import 'package:bizconnect_mobile/features/support/support_api.dart';

/// Platform standing of the signed-in owner's company. A suspended company keeps read access
/// (profile, memberships, invoices) while services refuse its business actions.
class CompanyStandingBuilder extends StatefulWidget {
  const CompanyStandingBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool suspended, String reason) builder;

  @override
  State<CompanyStandingBuilder> createState() => _CompanyStandingBuilderState();
}

class _CompanyStandingBuilderState extends State<CompanyStandingBuilder> {
  CompanyStandingBloc? _bloc;
  @override
  void initState() {
    super.initState();
    final access = context.read<AuthBloc>().state.access;
    if (access is ResolvedAccess && access.scopeType == 'COMPANY' && access.scopeId != null) {
      _bloc = CompanyStandingBloc(context.read<CompanyRepository>(), access.scopeId!)
        ..add(LoadRequested());
    }
  }

  @override
  void dispose() {
    _bloc?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _bloc == null
      ? widget.builder(context, false, '')
      : BlocBuilder<CompanyStandingBloc, LoadState<CompanyStanding>>(
          bloc: _bloc,
          builder: (context, state) =>
              widget.builder(context, state.data?.suspended ?? false, state.data?.reason ?? ''),
        );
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
    'dùng trợ lý AI, mua hoặc gia hạn gói. Nếu bị đình chỉ vì hồ sơ xác minh, hãy nộp đủ giấy tờ trong trang '
    'Doanh nghiệp: được duyệt là tự hoạt động lại. Trường hợp khác, hãy gửi yêu cầu hỗ trợ tới quản trị nền tảng.';
