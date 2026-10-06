import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/submission_cubit.dart';
import '../../data/company_repository.dart';

class CompanyAccessCubit extends SubmissionCubit<ResolvedAccess?> {
  CompanyAccessCubit(this.repository);
  final CompanyRepository repository;
  Future<void> verify(String companyId) => run(() => repository.verifyOwner(companyId.trim()));
}

class CompanyAccessPage extends StatelessWidget {
  const CompanyAccessPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CompanyAccessCubit(context.read<CompanyRepository>()),
    child: const _AccessForm(),
  );
}

class _AccessForm extends StatefulWidget {
  const _AccessForm();
  @override
  State<_AccessForm> createState() => _AccessFormState();
}

class _AccessFormState extends State<_AccessForm> {
  final _company = TextEditingController();
  @override
  void dispose() {
    _company.dispose();
    super.dispose();
  }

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
      subtitle: 'Nhập mã doanh nghiệp được cung cấp trong hồ sơ để kiểm tra quyền của tài khoản.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Mã doanh nghiệp',
            controller: _company,
            enabled: !state.isSubmitting,
          ),
          const InlineAlert(
            message:
                'Doanh nghiệp đã được duyệt không đồng nghĩa quyền chủ doanh nghiệp đã sẵn sàng. Chỉ quyền được IAM xác minh mới mở khu vực doanh nghiệp.',
          ),
          if (state.status == SubmissionStatus.failure)
            const InlineAlert(
              tone: AlertTone.danger,
              message: 'Chưa thể xác minh quyền. Kiểm tra mã doanh nghiệp và thử lại.',
            ),
          if (state.status == SubmissionStatus.success && state.result == null)
            const InlineAlert(
              message:
                  'Quyền chủ doanh nghiệp đang chờ cấp hoặc chưa được xác nhận cho tài khoản này.',
            ),
          LoadingButton(
            label: 'Kiểm tra quyền truy cập',
            loading: state.isSubmitting,
            onPressed: () => context.read<CompanyAccessCubit>().verify(_company.text),
          ),
        ],
      ),
    ),
  );
}
