import 'package:bizconnect_mobile/core/error/app_failure.dart';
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
import '../bloc/registration_bloc.dart';
import '../../../../core/bloc/submission_bloc.dart';
import '../widgets/password_requirements.dart';
import '../widgets/login_screen.dart';
part 'register_form.dart';
part 'register_fields.dart';
part 'display_name_field.dart';
part 'registered_view.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RegistrationBloc(context.read<AuthRepository>()),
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
    context.read<RegistrationBloc>().add(
      RegistrationSubmitted(
        displayName: _displayName.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegistrationBloc, SubmissionState<String>>(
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
          child: _RegisterForm(
            formKey: _formKey,
            failure: failure,
            field: field,
            displayName: _displayName,
            busy: busy,
            email: _email,
            phone: _phone,
            password: _password,
            confirmation: _confirmation,
            serverError: serverError,
            submit: _submit,
          ),
        );
      },
    );
  }
}
