import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';

import '../../domain/auth_validators.dart';

import '../bloc/submission_cubit.dart';
import 'password_requirements.dart';
import 'login_screen.dart';

class PasswordRecoveryResetPasswordContent extends StatelessWidget {
  const PasswordRecoveryResetPasswordContent({
    super.key,
    required this.formKey,
    required this.failure,
    required this.passwordError,
    required this.email,
    required this.code,
    required this.password,
    required this.confirmation,
    required this.state,
    required this.submit,
  });

  final GlobalKey<FormState> formKey;
  final AppFailure? failure;
  final String? passwordError;
  final TextEditingController email;
  final TextEditingController code;
  final TextEditingController password;
  final TextEditingController confirmation;

  final SubmissionState<void> state;

  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    final formKey = this.formKey;
    final failure = this.failure;
    final passwordError = this.passwordError;
    final email = this.email;
    final code = this.code;
    final password = this.password;
    final confirmation = this.confirmation;
    final state = this.state;
    final submit = this.submit;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failure != null && passwordError == null) ...[
            InlineAlert(tone: AlertTone.danger, message: authFailureMessage(failure)),
            const SizedBox(height: AppSpacing.s4),
          ],
          AppTextField(
            label: 'Email',
            controller: email,
            isRequired: true,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.email,
            enabled: !state.isSubmitting,
          ),
          const SizedBox(height: AppSpacing.s4),
          AppTextField(
            label: 'Mã đặt lại (6 số)',
            controller: code,
            isRequired: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: AuthValidators.totpCode,
            helper: const Text('Mã hết hạn sau 30 phút và ngừng dùng được sau 5 lần sai.'),
            enabled: !state.isSubmitting,
          ),
          const SizedBox(height: AppSpacing.s4),
          PasswordTextField(
            label: 'Mật khẩu mới',
            controller: password,
            autofillHints: const [AutofillHints.newPassword],
            validator: AuthValidators.newPassword,
            errorText: passwordError,
            helper: PasswordRequirements(controller: password),
            enabled: !state.isSubmitting,
          ),
          const SizedBox(height: AppSpacing.s4),
          PasswordTextField(
            label: 'Nhập lại mật khẩu mới',
            controller: confirmation,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => AuthValidators.confirmation(password.text, value),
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
    );
  }
}
