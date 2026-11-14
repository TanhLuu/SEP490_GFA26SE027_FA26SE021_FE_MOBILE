import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Email verification with the 6-digit code IAM emails at registration, plus "send a new code".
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
  final _form = GlobalKey<FormState>();
  String? _emailError;
  final _code = TextEditingController();
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _code.dispose();
    _email.dispose();
    super.dispose();
  }

  void _verify() {
    FocusScope.of(context).unfocus();
    setState(() => _emailError = null);
    if (_form.currentState!.validate()) {
      context.read<_VerifyCubit>().verifyEmail(_email.text, _code.text);
    }
  }

  // A new code needs only the email.
  void _resend() {
    FocusScope.of(context).unfocus();
    final error = AuthValidators.email(_email.text);
    setState(() => _emailError = error);
    if (error == null) context.read<_ResendCubit>().resendVerification(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    final verify = context.watch<_VerifyCubit>().state;
    final resend = context.watch<_ResendCubit>().state;

    if (verify.status == SubmissionStatus.success) {
      return const _VerifyEmailViewContent();
    }

    return FormScreen(
      signedOut: true,
      appBarTitle: 'Xác thực email',
      title: 'Nhập mã xác minh',
      subtitle: 'BizConnect đã gửi mã 6 số tới email đăng ký của bạn.',
      child: Form(
        key: _form,
        child: _VerifyEmailViewSummary(
          verify: verify,
          email: _email,
          emailError: _emailError,
          resend: resend,
          code: _code,
          validatorCallback0: AuthValidators.totpCode,
          onFieldSubmittedCallback1: (_) => _verify(),
          onPressedCallback2: _verify,
          onPressedCallback3: _resend,
        ),
      ),
    );
  }
}

class _VerifyEmailViewSummary extends StatelessWidget {
  const _VerifyEmailViewSummary({
    required this.verify,
    required this.email,
    required this.emailError,
    required this.resend,
    required this.code,
    required this.validatorCallback0,
    required this.onFieldSubmittedCallback1,
    required this.onPressedCallback2,
    required this.onPressedCallback3,
  });

  final SubmissionState<void> verify;
  final TextEditingController email;
  final String? emailError;
  final SubmissionState<void> resend;
  final TextEditingController code;

  final String? Function(String?)? validatorCallback0;

  final void Function(String)? onFieldSubmittedCallback1;

  final void Function()? onPressedCallback2;

  final void Function()? onPressedCallback3;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final verify = this.verify;
    final email = this.email;
    final emailError = this.emailError;
    final resend = this.resend;
    final code = this.code;
    final validatorCallback0 = this.validatorCallback0;
    final onFieldSubmittedCallback1 = this.onFieldSubmittedCallback1;
    final onPressedCallback2 = this.onPressedCallback2;
    final onPressedCallback3 = this.onPressedCallback3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (verify.failure != null) ...[
          InlineAlert(tone: AlertTone.danger, message: authFailureMessage(verify.failure!)),
          const SizedBox(height: AppSpacing.s4),
        ],
        _VerifyEmailViewDetails(
          email: email,
          emailError: emailError,
          verify: verify,
          resend: resend,
        ),
        const SizedBox(height: AppSpacing.s4),
        AppTextField(
          label: 'Mã xác minh (6 số)',
          controller: code,
          isRequired: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          validator: validatorCallback0,
          enabled: !verify.isSubmitting,
          onFieldSubmitted: onFieldSubmittedCallback1,
        ),
        const SizedBox(height: AppSpacing.s4),
        LoadingButton(
          label: 'Xác thực email',
          loading: verify.isSubmitting,
          onPressed: onPressedCallback2,
        ),
        const SizedBox(height: AppSpacing.s8),
        Semantics(header: true, child: Text('Chưa nhận được mã?', style: AppTypography.titleSmall)),
        const SizedBox(height: AppSpacing.s2),
        Text(
          'Kiểm tra thư mục Spam. Mã có hiệu lực 24 giờ và ngừng dùng được sau 5 lần nhập sai.',
          style: AppTypography.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.s3),
        if (resend.status == SubmissionStatus.success) ...[
          const InlineAlert(
            tone: AlertTone.success,
            message: 'Nếu tài khoản đủ điều kiện, mã xác minh mới sẽ được gửi tới email này.',
          ),
          const SizedBox(height: AppSpacing.s3),
        ],
        if (resend.failure != null) ...[
          InlineAlert(tone: AlertTone.danger, message: authFailureMessage(resend.failure!)),
          const SizedBox(height: AppSpacing.s3),
        ],
        LoadingButton(
          label: 'Gửi lại mã',
          variant: LoadingButtonVariant.outline,
          loading: resend.isSubmitting,
          onPressed: onPressedCallback3,
        ),
      ],
    );
  }
}

class _VerifyEmailViewDetails extends StatelessWidget {
  const _VerifyEmailViewDetails({
    required this.email,
    required this.emailError,
    required this.verify,
    required this.resend,
  });

  final TextEditingController email;
  final String? emailError;
  final SubmissionState<void> verify;
  final SubmissionState<void> resend;

  @override
  Widget build(BuildContext context) {
    final email = this.email;
    final emailError = this.emailError;
    final verify = this.verify;
    final resend = this.resend;
    return AppTextField(
      label: 'Email đăng ký',
      controller: email,
      isRequired: true,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      textInputAction: TextInputAction.next,
      validator: AuthValidators.email,
      errorText: emailError,
      enabled: !verify.isSubmitting && !resend.isSubmitting,
    );
  }
}

class _VerifyEmailViewContent extends StatelessWidget {
  const _VerifyEmailViewContent();

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      signedOut: true,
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
}
