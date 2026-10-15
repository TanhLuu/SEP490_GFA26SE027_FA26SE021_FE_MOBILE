import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../auth_route_paths.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/submission_cubit.dart';

/// Manual entry of the IAM verification token (mobile email deep links are not configured yet),
/// plus a neutral "resend" form.
class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key, this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AuthRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => _VerifyCubit(repository)),
        BlocProvider(create: (_) => _ResendCubit(repository)),
      ],
      child: _VerifyEmailView(email: email ?? ''),
    );
  }
}

class _VerifyCubit extends AccountActionCubit {
  _VerifyCubit(super.repository);
}

class _ResendCubit extends AccountActionCubit {
  _ResendCubit(super.repository);
}

class _VerifyEmailView extends StatefulWidget {
  const _VerifyEmailView({required this.email});

  final String email;

  @override
  State<_VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<_VerifyEmailView> {
  final _verifyForm = GlobalKey<FormState>();
  final _resendForm = GlobalKey<FormState>();
  final _token = TextEditingController();
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _token.dispose();
    _email.dispose();
    super.dispose();
  }

  void _verify() {
    FocusScope.of(context).unfocus();
    if (_verifyForm.currentState!.validate()) context.read<_VerifyCubit>().verifyEmail(_token.text);
  }

  void _resend() {
    FocusScope.of(context).unfocus();
    if (_resendForm.currentState!.validate()) {
      context.read<_ResendCubit>().resendVerification(_email.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verify = context.watch<_VerifyCubit>().state;
    final resend = context.watch<_ResendCubit>().state;

    if (verify.status == SubmissionStatus.success) {
      return FormScreen(
        appBarTitle: 'Xác thực email',
        title: 'Email đã được xác thực',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const InlineAlert(
              tone: AlertTone.success,
              message: 'Tài khoản của bạn đã được kích hoạt.',
            ),
            const SizedBox(height: AppSpacing.s6),
            LoadingButton(
              label: context.read<AuthBloc>().state.status == AuthStatus.authenticated
                  ? 'Tiếp tục'
                  : 'Đăng nhập ngay',
              onPressed: () {
                if (context.read<AuthBloc>().state.status == AuthStatus.authenticated) {
                  context.read<AuthBloc>().add(const AuthStarted());
                } else {
                  context.go(AuthRoutePaths.login, extra: LoginNotice.emailVerified);
                }
              },
            ),
          ],
        ),
      );
    }

    return FormScreen(
      appBarTitle: 'Xác thực email',
      title: 'Nhập mã xác thực',
      subtitle: 'Sao chép mã trong email BizConnect đã gửi cho bạn.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Form(
            key: _verifyForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (verify.failure != null) ...[
                  InlineAlert(tone: AlertTone.danger, message: authFailureMessage(verify.failure!)),
                  const SizedBox(height: AppSpacing.s4),
                ],
                AppTextField(
                  label: 'Mã xác thực',
                  controller: _token,
                  isRequired: true,
                  textInputAction: TextInputAction.done,
                  validator: AuthValidators.actionToken,
                  enabled: !verify.isSubmitting,
                  onFieldSubmitted: (_) => _verify(),
                ),
                const SizedBox(height: AppSpacing.s4),
                LoadingButton(
                  label: 'Xác thực email',
                  loading: verify.isSubmitting,
                  onPressed: _verify,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          const Divider(),
          const SizedBox(height: AppSpacing.s6),
          Form(
            key: _resendForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: const Text('Chưa nhận được email?', style: AppTypography.titleSmall),
                ),
                const SizedBox(height: AppSpacing.s3),
                if (resend.status == SubmissionStatus.success) ...[
                  const InlineAlert(
                    tone: AlertTone.success,
                    message:
                        'Nếu tài khoản đủ điều kiện, hướng dẫn xác thực sẽ được gửi tới email này.',
                  ),
                  const SizedBox(height: AppSpacing.s3),
                ],
                if (resend.failure != null) ...[
                  InlineAlert(tone: AlertTone.danger, message: authFailureMessage(resend.failure!)),
                  const SizedBox(height: AppSpacing.s3),
                ],
                AppTextField(
                  label: 'Email đăng ký',
                  controller: _email,
                  isRequired: true,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  validator: AuthValidators.email,
                  enabled: !resend.isSubmitting,
                  onFieldSubmitted: (_) => _resend(),
                ),
                const SizedBox(height: AppSpacing.s4),
                LoadingButton(
                  label: 'Gửi lại email xác thực',
                  variant: LoadingButtonVariant.outline,
                  loading: resend.isSubmitting,
                  onPressed: _resend,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
