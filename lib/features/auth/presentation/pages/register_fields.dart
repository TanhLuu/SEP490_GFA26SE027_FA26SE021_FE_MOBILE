part of 'register_page.dart';

class _RegisterViewContentSummary extends StatelessWidget {
  const _RegisterViewContentSummary({
    required this.failure,
    required this.field,
    required this.displayName,
    required this.serverError,
    required this.busy,
    required this.email,
    required this.phone,
    required this.password,
    required this.confirmation,
    required this.submit,
  });

  final AppFailure? failure;
  final AuthField? field;
  final TextEditingController displayName;
  final String? Function(AuthField) serverError;
  final bool busy;
  final TextEditingController email;
  final TextEditingController phone;
  final TextEditingController password;
  final TextEditingController confirmation;
  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    final failure = this.failure;
    final field = this.field;
    final displayName = this.displayName;
    final serverError = this.serverError;
    final busy = this.busy;
    final email = this.email;
    final phone = this.phone;
    final password = this.password;
    final confirmation = this.confirmation;
    final submit = this.submit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failure != null && field == null) ...[
          InlineAlert(tone: AlertTone.danger, message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.s4),
        ],
        _RegisterViewContentDetails(displayName: displayName, serverError: serverError, busy: busy),
        const SizedBox(height: AppSpacing.s4),
        AppTextField(
          label: 'Email',
          controller: email,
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
          controller: phone,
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
          controller: password,
          autofillHints: const [AutofillHints.newPassword],
          validator: AuthValidators.newPassword,
          errorText: serverError(AuthField.password),
          helper: PasswordRequirements(controller: password),
          enabled: !busy,
        ),
        const SizedBox(height: AppSpacing.s4),
        PasswordTextField(
          label: 'Nhập lại mật khẩu',
          controller: confirmation,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          validator: (value) => AuthValidators.confirmation(password.text, value),
          enabled: !busy,
          onFieldSubmitted: (_) => submit(),
        ),
        const SizedBox(height: AppSpacing.s6),
        LoginActionSurface(
          child: LoadingButton(
            label: busy ? 'Đang tạo tài khoản…' : 'Tạo tài khoản',
            loading: busy,
            onPressed: submit,
          ),
        ),
      ],
    );
  }
}
