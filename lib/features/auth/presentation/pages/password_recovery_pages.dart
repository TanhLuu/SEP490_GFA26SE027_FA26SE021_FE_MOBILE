import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../../domain/password_reset_link.dart';
import '../bloc/auth_bloc.dart';
import '../auth_route_paths.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/submission_cubit.dart';
import '../widgets/password_requirements.dart';
import '../widgets/login_screen.dart';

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
            return LoginScreen(
              showConnectionHeader: false,
              title: 'Kiểm tra email của bạn',
              footer: const _BackToLogin(),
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
                  LoginActionSurface(
                    child: LoadingButton(
                      label: 'Tôi đã có liên kết đặt lại',
                      onPressed: () => context.pushReplacement(AuthRoutePaths.resetPassword),
                    ),
                  ),
                ],
              ),
            );
          }

          return LoginScreen(
            showConnectionHeader: false,
            title: 'Quên mật khẩu?',
            subtitle: 'Nhập email đăng ký để nhận hướng dẫn đặt lại mật khẩu.',
            footer: _BackToLogin(enabled: !state.isSubmitting),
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
                  LoginActionSurface(
                    child: LoadingButton(
                      label: 'Gửi hướng dẫn',
                      loading: state.isSubmitting,
                      onPressed: submit,
                    ),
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

/// Uses an incoming token or a pasted email link; raw action tokens are never displayed.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, this.token});

  final String? token;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _link = TextEditingController();
  String? _token;

  @override
  void initState() {
    super.initState();
    if (AuthValidators.actionToken(widget.token) == null) _token = widget.token;
  }

  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _token = null;
    _link.dispose();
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
            _token = null;
            _link.clear();
            _password.clear();
            _confirmation.clear();
            final auth = context.read<AuthBloc>();
            if (auth.state.status != AuthStatus.unauthenticated) {
              auth.add(const AuthSecurityChangeSignedOut());
            }
            context.go(AuthRoutePaths.login, extra: LoginNotice.passwordReset);
          }
        },
        builder: (context, state) {
          void submit() {
            FocusScope.of(context).unfocus();
            if (_formKey.currentState!.validate()) {
              context.read<AccountActionCubit>().resetPassword(
                token: _token ?? passwordResetTokenFromLink(_link.text)!,
                newPassword: _password.text,
              );
            }
          }

          final failure = state.failure;
          final passwordError = failure != null && fieldForFailure(failure) == AuthField.password
              ? authFailureMessage(failure)
              : null;

          return LoginScreen(
            showConnectionHeader: false,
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
                    if (_token == null) ...[
                      AppTextField(
                        label: 'Liên kết đặt lại mật khẩu',
                        controller: _link,
                        obscureText: true,
                        isRequired: true,
                        validator: (value) => passwordResetTokenFromLink(value ?? '') == null
                            ? 'Dán đầy đủ liên kết đặt lại mật khẩu trong email.'
                            : null,
                        helper: const Text('Sao chép liên kết trong email và dán vào đây.'),
                        enabled: !state.isSubmitting,
                      ),
                      const SizedBox(height: AppSpacing.s4),
                    ],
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
                    LoginActionSurface(
                      child: LoadingButton(
                        label: 'Đặt lại mật khẩu',
                        loading: state.isSubmitting,
                        onPressed: submit,
                      ),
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

class _BackToLogin extends StatelessWidget {
  const _BackToLogin({this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: enabled ? () => context.go(AuthRoutePaths.login) : null,
    icon: const Icon(Icons.arrow_back_rounded, size: 18),
    label: const Text('Quay lại đăng nhập'),
  );
}
