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
import '../auth_route_paths.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/submission_cubit.dart';
import '../widgets/password_requirements.dart';
import '../widgets/login_screen.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RegistrationCubit(context.read<AuthRepository>()),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_displayName, _email, _phone, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    // The confirmation is checked locally only; IAM's RegisterRequest has no such member.
    context.read<RegistrationCubit>().submit(
      displayName: _displayName.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegistrationCubit, SubmissionState<String>>(
      builder: (context, state) {
        final registeredEmail = state.result;
        if (state.status == SubmissionStatus.success && registeredEmail != null) {
          return _RegisteredView(email: registeredEmail);
        }
        final failure = state.failure;
        final field = failure == null ? null : fieldForFailure(failure);
        String? serverError(AuthField target) =>
            field == target && failure != null ? authFailureMessage(failure) : null;
        final busy = state.isSubmitting;

        return LoginScreen(
          showConnectionHeader: false,
          title: 'Tạo tài khoản',
          subtitle: 'Tài khoản cá nhân dùng để truy cập BizConnect.',
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Đã có tài khoản?'),
              TextButton(
                onPressed: busy ? null : () => context.go(AuthRoutePaths.login),
                child: const Text('Đăng nhập'),
              ),
            ],
          ),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure != null && field == null) ...[
                    InlineAlert(tone: AlertTone.danger, message: authFailureMessage(failure)),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  AppTextField(
                    label: 'Họ và tên',
                    controller: _displayName,
                    isRequired: true,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    validator: AuthValidators.displayName,
                    errorText: serverError(AuthField.displayName),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    isRequired: true,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: AuthValidators.email,
                    errorText: serverError(AuthField.email),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  AppTextField(
                    label: 'Số điện thoại',
                    controller: _phone,
                    maxLength: 10,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    validator: AuthValidators.phone,
                    errorText: serverError(AuthField.phone),
                    helper: const Text('Không bắt buộc.'),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  PasswordTextField(
                    label: 'Mật khẩu',
                    controller: _password,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthValidators.newPassword,
                    errorText: serverError(AuthField.password),
                    helper: PasswordRequirements(controller: _password),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  PasswordTextField(
                    label: 'Nhập lại mật khẩu',
                    controller: _confirmation,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (value) => AuthValidators.confirmation(_password.text, value),
                    enabled: !busy,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoginActionSurface(
                    child: LoadingButton(
                      label: busy ? 'Đang tạo tài khoản…' : 'Tạo tài khoản',
                      loading: busy,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RegisteredView extends StatelessWidget {
  const _RegisteredView({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      showConnectionHeader: false,
      title: 'Kiểm tra email của bạn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineAlert(
            tone: AlertTone.success,
            message:
                'Tài khoản đã được tạo. Hướng dẫn xác thực đã được gửi tới $email. '
                'Vui lòng xác thực email trước khi đăng nhập.',
          ),
          const SizedBox(height: AppSpacing.s6),
          LoginActionSurface(
            child: LoadingButton(
              label: 'Nhập mã xác thực',
              onPressed: () => context.pushReplacement(AuthRoutePaths.verifyEmail, extra: email),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          LoadingButton(
            label: 'Đến trang đăng nhập',
            variant: LoadingButtonVariant.outline,
            onPressed: () => context.go(AuthRoutePaths.login, extra: LoginNotice.registered),
          ),
        ],
      ),
    );
  }
}
