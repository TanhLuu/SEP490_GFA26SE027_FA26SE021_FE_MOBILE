import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/status_message_view.dart';
import 'package:bizconnect_mobile/features/account/account_api.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import '../bloc/auth_bloc.dart';

/// Account self-service stays available whatever the access context (it is account-level).
class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) => LoadingButton(
    label: 'Tài khoản của tôi',
    onPressed: () => context.push(AccountRoutePaths.account),
  );
}

/// Signs out once; shared by the two access-state screens.
class _SignOutButton extends StatefulWidget {
  const _SignOutButton();

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  bool _signingOut = false;

  @override
  Widget build(BuildContext context) {
    return LoadingButton(
      label: 'Đăng xuất',
      variant: LoadingButtonVariant.outline,
      loading: _signingOut,
      onPressed: () {
        setState(() => _signingOut = true);
        context.read<AuthBloc>().add(const AuthLogoutRequested());
      },
    );
  }
}

/// IAM resolved a SYSTEM role that the Business Owner app does not serve (SUPER_ADMIN or
/// ASSOCIATION_ADMIN). Informational, not an error: the account is valid on BizConnect Web.
class WebOnlyAccessPage extends StatelessWidget {
  const WebOnlyAccessPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: StatusMessageView(
        icon: Icons.desktop_windows_outlined,
        title: 'Loại tài khoản này dùng trên BizConnect Web',
        message:
            'Ứng dụng di động BizConnect dành cho Chủ doanh nghiệp. Tài khoản của bạn được hỗ trợ '
            'đầy đủ trên BizConnect Web.',
        actions: [_AccountButton(), _SignOutButton()],
      ),
    );
  }
}

/// IAM reported no application context (no PLATFORM role, no Company owner access). Neutral:
/// not an authorization failure, and no role is assumed.
class AccessContextUnavailablePage extends StatelessWidget {
  const AccessContextUnavailablePage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = context.select((AuthBloc bloc) => bloc.state.account?.email);
    return Scaffold(
      body: StatusMessageView(
        icon: Icons.manage_accounts_outlined,
        title: 'Ngữ cảnh truy cập ứng dụng chưa khả dụng',
        message: [
          'Hệ thống chưa thể xác định khu vực làm việc cho tài khoản của bạn. '
              'Vui lòng thử lại sau.',
          if (email != null) 'Đang đăng nhập: $email',
        ].join('\n\n'),
        actions: [
          LoadingButton(
            label: 'Kiểm tra quyền doanh nghiệp',
            onPressed: () => context.push(companyAccessPath),
          ),
          const _AccountButton(),
          const _SignOutButton(),
        ],
      ),
    );
  }
}
