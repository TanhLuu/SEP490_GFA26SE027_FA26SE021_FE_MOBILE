import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';

import '../auth_route_paths.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/submission_cubit.dart';

import '../widgets/login_screen.dart';
import '../widgets/password_recovery_back_to_login.dart';
import '../widgets/password_recovery_forgot_password_content.dart';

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
              footer: const PasswordRecoveryBackToLogin(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InlineAlert(
                    tone: AlertTone.success,
                    message:
                        'Nếu ${AuthValidators.normalizeEmail(_email.text)} thuộc một tài khoản đủ '
                        'điều kiện, BizConnect sẽ gửi mã đặt lại mật khẩu 6 số tới email này. Mã '
                        'có hiệu lực 30 phút.',
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoginActionSurface(
                    child: LoadingButton(
                      label: 'Nhập mã đặt lại',
                      onPressed: () => context.pushReplacement(
                        AuthRoutePaths.resetPassword,
                        extra: AuthValidators.normalizeEmail(_email.text),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return PasswordRecoveryForgotPasswordContent(
            formKey: _formKey,
            email: _email,
            state: state,
            submit: submit,
          );
        },
      ),
    );
  }
}
