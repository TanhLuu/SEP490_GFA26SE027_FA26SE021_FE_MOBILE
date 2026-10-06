import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/domain/auth_error_messages.dart';
import '../../../auth/domain/auth_validators.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/submission_cubit.dart';
import '../../../auth/presentation/widgets/password_requirements.dart';
import '../../domain/account_error_messages.dart';
import '../../domain/account_repository.dart';
import '../bloc/account_cubits.dart';

/// IAM `ChangePasswordRequest` {currentPassword, newPassword}. On success IAM revokes every session,
/// so the app ends the local session and returns to login.
class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChangePasswordCubit(context.read<AccountRepository>()),
      child: const _ChangePasswordView(),
    );
  }
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _clearPasswords() {
    _current.clear();
    _new.clear();
    _confirmation.clear();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ChangePasswordCubit>().submit(
      currentPassword: _current.text,
      newPassword: _new.text,
    );
  }

  void _onSubmission(BuildContext context, SubmissionState<void> state) {
    if (state.status == SubmissionStatus.failure) {
      _current.clear();
      return;
    }
    if (state.status == SubmissionStatus.success) {
      _clearPasswords();
      // IAM already revoked every session, including this one.
      context.read<AuthBloc>().add(const AuthSecurityChangeSignedOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChangePasswordCubit, SubmissionState<void>>(
      listener: _onSubmission,
      builder: (context, state) {
        final failure = state.failure;
        final newPasswordError = failure != null && fieldForFailure(failure) == AuthField.password
            ? accountFailureMessage(failure)
            : null;
        final currentError = failure?.code == 'CURRENT_PASSWORD_INVALID'
            ? accountFailureMessage(failure!)
            : null;
        final busy = state.isSubmitting;

        return FormScreen(
          appBarTitle: 'Đổi mật khẩu',
          title: 'Đổi mật khẩu',
          subtitle: 'Sau khi đổi, mọi phiên đăng nhập sẽ kết thúc và bạn cần đăng nhập lại.',
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure != null && newPasswordError == null && currentError == null) ...[
                    InlineAlert(tone: AlertTone.danger, message: accountFailureMessage(failure)),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  PasswordTextField(
                    label: 'Mật khẩu hiện tại',
                    controller: _current,
                    autofillHints: const [AutofillHints.password],
                    validator: AuthValidators.loginPassword,
                    errorText: currentError,
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  PasswordTextField(
                    label: 'Mật khẩu mới',
                    controller: _new,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthValidators.newPassword,
                    errorText: newPasswordError,
                    helper: PasswordRequirements(controller: _new),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  PasswordTextField(
                    label: 'Nhập lại mật khẩu mới',
                    controller: _confirmation,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (value) => AuthValidators.confirmation(_new.text, value),
                    enabled: !busy,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoadingButton(label: 'Đổi mật khẩu', loading: busy, onPressed: _submit),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
