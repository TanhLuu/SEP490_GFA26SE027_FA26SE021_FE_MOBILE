import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';

import '../bloc/auth_bloc.dart';
import '../auth_route_paths.dart';
import '../bloc/account_action_bloc.dart';
import '../../../../core/bloc/submission_bloc.dart';

import '../widgets/login_screen.dart';
import '../widgets/reset_password_form.dart';

/// The 6-digit code from the reset email (typed, or filled in from the email's link) and the new password.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, this.email, this.code});

  final String? email;
  final String? code;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email ?? '');
  late final _code = TextEditingController(
    text: RegExp(r'^\d{6}$').hasMatch(widget.code ?? '') ? widget.code : '',
  );
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountActionBloc(context.read<AuthRepository>()),
      child: BlocConsumer<AccountActionBloc, SubmissionState<void>>(
        listener: (context, state) {
          if (state.status == SubmissionStatus.success) {
            _code.clear();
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
              context.read<AccountActionBloc>().add(
                AccountActionResetPasswordRequested(
                  email: _email.text,
                  code: _code.text,
                  newPassword: _password.text,
                ),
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
            subtitle:
                'Nhập mã 6 số trong email đặt lại mật khẩu. Mọi phiên đăng nhập hiện có của tài '
                'khoản sẽ bị đăng xuất.',
            child: AutofillGroup(
              child: ResetPasswordForm(
                formKey: _formKey,
                failure: failure,
                passwordError: passwordError,
                email: _email,
                code: _code,
                password: _password,
                confirmation: _confirmation,
                state: state,
                submit: submit,
              ),
            ),
          );
        },
      ),
    );
  }
}
