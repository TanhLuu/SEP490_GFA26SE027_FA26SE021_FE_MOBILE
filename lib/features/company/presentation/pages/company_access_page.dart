import '../../../../core/bloc/submission_bloc.dart';
import '../bloc/company_access_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/company_repository.dart';

class CompanyAccessPage extends StatelessWidget {
  const CompanyAccessPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CompanyAccessBloc(context.read<CompanyRepository>()),
    child: const _AccessCheck(),
  );
}

class _AccessCheck extends StatelessWidget {
  const _AccessCheck();

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<CompanyAccessBloc, SubmissionState<ResolvedAccess?>>(
    listener: (context, state) {
      final auth = context.read<AuthBloc>();
      if (state.status == SubmissionStatus.success &&
          state.result != null &&
          auth.state.account != null) {
        auth.add(
          AuthSessionEstablished(
            SessionContext(account: auth.state.account!, access: state.result!),
          ),
        );
      }
    },
    builder: (context, state) => FormScreen(
      title: 'Kết nối doanh nghiệp',
      appBarTitle: 'Quyền chủ doanh nghiệp',
      subtitle: 'Kiểm tra doanh nghiệp mà tài khoản của bạn có quyền chủ sở hữu.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineAlert(
            message:
                'Sau khi hồ sơ được duyệt, quyền chủ doanh nghiệp cần được hệ thống xác nhận trước khi mở khu vực doanh nghiệp.',
          ),
          if (state.status == SubmissionStatus.failure)
            const InlineAlert(
              tone: AlertTone.danger,
              message: 'Chưa thể kiểm tra quyền lúc này. Vui lòng thử lại.',
            ),
          if (state.status == SubmissionStatus.success && state.result == null)
            const InlineAlert(
              message:
                  'Quyền chủ doanh nghiệp chưa được xác nhận cho tài khoản này. Nếu hồ sơ vừa được duyệt, quyền có thể cần thêm ít phút để được cấp.',
            ),
          LoadingButton(
            label: 'Kiểm tra quyền doanh nghiệp',
            loading: state.isSubmitting,
            onPressed: () =>
                context.read<CompanyAccessBloc>().add(const CompanyAccessDiscoverRequested()),
          ),
        ],
      ),
    ),
  );
}
