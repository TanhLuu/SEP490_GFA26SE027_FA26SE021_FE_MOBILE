part of 'register_page.dart';

class _RegisterViewContentDetails extends StatelessWidget {
  const _RegisterViewContentDetails({
    required this.displayName,
    required this.serverError,
    required this.busy,
  });

  final TextEditingController displayName;
  final String? Function(AuthField) serverError;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final displayName = this.displayName;
    final serverError = this.serverError;
    final busy = this.busy;
    return AppTextField(
      label: 'Họ và tên',
      controller: displayName,
      isRequired: true,
      maxLength: 150,
      textCapitalization: TextCapitalization.words,
      autofillHints: const [AutofillHints.name],
      validator: AuthValidators.displayName,
      errorText: serverError(AuthField.displayName),
      enabled: !busy,
    );
  }
}
