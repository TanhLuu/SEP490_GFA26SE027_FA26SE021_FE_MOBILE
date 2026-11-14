import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';

import '../../domain/auth_validators.dart';

import '../bloc/submission_cubit.dart';

import 'login_screen.dart';
import 'password_recovery_back_to_login.dart';

class PasswordRecoveryForgotPasswordContent extends StatelessWidget {
  const PasswordRecoveryForgotPasswordContent({
    super.key,
    required this.formKey,
    required this.email,
    required this.state,
    required this.submit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;

  final SubmissionState<void> state;

  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    final formKey = this.formKey;
    final email = this.email;
    final state = this.state;
    final submit = this.submit;
    return LoginScreen(
      showConnectionHeader: false,
      title: 'Quên mật khẩu?',
      subtitle: 'Nhập email đăng ký để nhận mã đặt lại mật khẩu.',
      footer: PasswordRecoveryBackToLogin(enabled: !state.isSubmitting),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.failure != null) ...[
              InlineAlert(tone: AlertTone.danger, message: authFailureMessage(state.failure!)),
              const SizedBox(height: AppSpacing.s4),
            ],
            AppTextField(
              label: 'Email',
              controller: email,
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
              child: LoadingButton(label: 'Gửi mã', loading: state.isSubmitting, onPressed: submit),
            ),
          ],
        ),
      ),
    );
  }
}
