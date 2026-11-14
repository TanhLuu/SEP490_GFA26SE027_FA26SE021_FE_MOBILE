part of 'register_page.dart';

class _RegisterForm extends StatelessWidget {
  const _RegisterForm({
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
    return AutofillGroup(
      child: Form(
        key: formKey,
        child: _RegisterFields(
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
