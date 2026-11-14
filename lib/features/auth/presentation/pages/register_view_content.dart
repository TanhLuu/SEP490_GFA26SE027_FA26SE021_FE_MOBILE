part of 'register_page.dart';

class _RegisterViewContent extends StatelessWidget {
  const _RegisterViewContent({
    required this.formKey,
    required this.failure,
    required this.field,
    required this.displayName,
    required this.busy,
    required this.email,
    required this.phone,
    required this.password,
    required this.confirmation,
    required this.serverError,
    required this.submit,
  });

  final GlobalKey<FormState> formKey;
  final AppFailure? failure;
  final AuthField? field;
  final TextEditingController displayName;
  final bool busy;
  final TextEditingController email;
  final TextEditingController phone;
  final TextEditingController password;
  final TextEditingController confirmation;

  final String? Function(AuthField) serverError;

  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    final formKey = this.formKey;
    final failure = this.failure;
    final field = this.field;
    final displayName = this.displayName;
    final busy = this.busy;
    final email = this.email;
    final phone = this.phone;
    final password = this.password;
    final confirmation = this.confirmation;
    final serverError = this.serverError;
    final submit = this.submit;
    return AutofillGroup(
      child: Form(
        key: formKey,
        child: _RegisterViewContentSummary(
          failure: failure,
          field: field,
          displayName: displayName,
          serverError: serverError,
          busy: busy,
          email: email,
          phone: phone,
          password: password,
          confirmation: confirmation,
          submit: submit,
        ),
      ),
    );
  }
}
