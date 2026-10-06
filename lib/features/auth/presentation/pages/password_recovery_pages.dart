import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../auth_route_paths.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/submission_cubit.dart';
import '../widgets/password_requirements.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountActionCubit(context.read<AuthRepository>()),
      child: BlocBuilder<AccountActionCubit, SubmissionState<void>>(
        builder: (context, state) {
          void submit() {
            FocusScope.of(context).unfocus();
            if (_formKey.currentState!.validate()) {
              context.read<AccountActionCubit>().forgotPassword(_email.text);
            }
          }

          if (state.status == SubmissionStatus.success) {
            // Same message for every address: IAM does not reveal whether an account exists.
            return FormScreen(
              appBarTitle: 'Quên mật khẩu',
              title: 'Kiểm tra email của bạn',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InlineAlert(
                    tone: AlertTone.success,
                    message:
                        'Nếu ${AuthValidators.normalizeEmail(_email.text)} thuộc một tài khoản đủ '
                        'điều kiện, hướng dẫn đặt lại mật khẩu sẽ được gửi tới email này.',
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoadingButton(
                    label: 'Tôi đã có mã đặt lại',
                    onPressed: () => context.pushReplacement(AuthRoutePaths.resetPassword),
                  ),
                ],
              ),
            );
          }

          return FormScreen(
            appBarTitle: 'Quên mật khẩu',
            title: 'Đặt lại mật khẩu',
            subtitle: 'Nhập email đăng ký để nhận hướng dẫn đặt lại mật khẩu.',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.failure != null) ...[
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: authFailureMessage(state.failure!),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    isRequired: true,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.done,
                    validator: AuthValidators.email,
                    enabled: !state.isSubmitting,
                    onFieldSubmitted: (_) => submit(),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoadingButton(
                    label: 'Gửi hướng dẫn',
                    loading: state.isSubmitting,
                    onPressed: submit,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Manual entry of the IAM reset token (mobile email deep links are not configured yet).
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _token = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _token.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountActionCubit(context.read<AuthRepository>()),
      child: BlocConsumer<AccountActionCubit, SubmissionState<void>>(
        listener: (context, state) {
          if (state.status == SubmissionStatus.success) {
            context.go(AuthRoutePaths.login, extra: LoginNotice.passwordReset);
          }
        },
        builder: (context, state) {
          void submit() {
            FocusScope.of(context).unfocus();
            if (_formKey.currentState!.validate()) {
              context.read<AccountActionCubit>().resetPassword(
                token: _token.text,
                newPassword: _password.text,
              );
            }
          }

          final failure = state.failure;
          final passwordError = failure != null && fieldForFailure(failure) == AuthField.password
              ? authFailureMessage(failure)
              : null;

          return FormScreen(
            appBarTitle: 'Đặt lại mật khẩu',
            title: 'Tạo mật khẩu mới',
            subtitle: 'Mọi phiên đăng nhập hiện có của tài khoản sẽ bị đăng xuất.',
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (failure != null && passwordError == null) ...[
                      InlineAlert(tone: AlertTone.danger, message: authFailureMessage(failure)),
                      const SizedBox(height: AppSpacing.s4),
                    ],
                    AppTextField(
                      label: 'Mã đặt lại mật khẩu',
                      controller: _token,
                      isRequired: true,
                      validator: AuthValidators.actionToken,
                      helper: const Text('Mã có trong email đặt lại mật khẩu.'),
                      enabled: !state.isSubmitting,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    PasswordTextField(
                      label: 'Mật khẩu mới',
                      controller: _password,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: AuthValidators.newPassword,
                      errorText: passwordError,
                      helper: PasswordRequirements(controller: _password),
                      enabled: !state.isSubmitting,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    PasswordTextField(
                      label: 'Nhập lại mật khẩu mới',
                      controller: _confirmation,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: (value) => AuthValidators.confirmation(_password.text, value),
                      enabled: !state.isSubmitting,
                      onFieldSubmitted: (_) => submit(),
                    ),
                    const SizedBox(height: AppSpacing.s6),
                    LoadingButton(
                      label: 'Đặt lại mật khẩu',
                      loading: state.isSubmitting,
                      onPressed: submit,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
