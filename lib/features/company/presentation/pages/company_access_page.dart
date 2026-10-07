import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/submission_cubit.dart';
import '../../data/company_repository.dart';

/// Re-runs IAM Company discovery; the Company is never typed in, stored or read from a registration.
class CompanyAccessCubit extends SubmissionCubit<ResolvedAccess?> {
  CompanyAccessCubit(this.repository);
  final CompanyRepository repository;
  Future<void> discover() => run(repository.discoverOwner);
}

class CompanyAccessPage extends StatelessWidget {
  const CompanyAccessPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CompanyAccessCubit(context.read<CompanyRepository>()),
    child: const _AccessCheck(),
  );
}

class _AccessCheck extends StatelessWidget {
  const _AccessCheck();

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<CompanyAccessCubit, SubmissionState<ResolvedAccess?>>(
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
      subtitle: 'BizConnect hỏi IAM doanh nghiệp mà tài khoản này là chủ sở hữu.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineAlert(
            message:
                'Doanh nghiệp đã được duyệt không đồng nghĩa quyền chủ doanh nghiệp đã sẵn sàng. Chỉ quyền được IAM xác minh mới mở khu vực doanh nghiệp.',
          ),
          if (state.status == SubmissionStatus.failure)
            const InlineAlert(
              tone: AlertTone.danger,
              message: 'Chưa thể kiểm tra quyền lúc này. Vui lòng thử lại.',
            ),
          if (state.status == SubmissionStatus.success && state.result == null)
            const InlineAlert(
              message:
                  'IAM chưa xác nhận quyền chủ doanh nghiệp cho tài khoản này. Nếu hồ sơ vừa được duyệt, quyền có thể cần thêm ít phút để được cấp.',
            ),
          LoadingButton(
            label: 'Kiểm tra lại với IAM',
            loading: state.isSubmitting,
            onPressed: () => context.read<CompanyAccessCubit>().discover(),
          ),
        ],
      ),
    ),
  );
}
