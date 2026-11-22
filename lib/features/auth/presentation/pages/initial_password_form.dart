import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_validators.dart';
import '../bloc/account_action_bloc.dart';
import '../../../../core/bloc/submission_bloc.dart';
import '../widgets/password_requirements.dart';

/// Lives only on the login page. Neither challenge nor draft is persisted.
class InitialPasswordForm extends StatefulWidget {
  const InitialPasswordForm({
    super.key,
    required this.challenge,
    required this.onSuccess,
    required this.onCancel,
  });
  final LoginNeedsInitialPassword challenge;
  final VoidCallback onSuccess;
  final VoidCallback onCancel;
  @override
  State<InitialPasswordForm> createState() => _InitialPasswordFormState();
}

class _InitialPasswordFormState extends State<InitialPasswordForm> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  @override
  void dispose() {
    _password.clear();
    _confirmation.clear();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AccountActionBloc(context.read<AuthRepository>()),
    child: BlocConsumer<AccountActionBloc, SubmissionState<void>>(
      listener: (_, state) {
        if (state.status == SubmissionStatus.success) {
          _password.clear();
          _confirmation.clear();
          widget.onSuccess();
        }
      },
      builder: (context, state) {
        void submit() {
          FocusScope.of(context).unfocus();
          if (_form.currentState!.validate()) {
            context.read<AccountActionBloc>().add(
              AccountActionCompleteInitialPasswordRequested(
                challengeToken: widget.challenge.challengeToken,
                newPassword: _password.text,
              ),
            );
          }
        }

        return FormScreen(
          title: 'Đổi mật khẩu lần đầu',
          subtitle:
              'Tạo mật khẩu riêng trước khi đăng nhập. Mật khẩu tạm sẽ không còn sử dụng được.',
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.failure != null) ...[
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: authFailureMessage(state.failure!),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  PasswordTextField(
                    label: 'Mật khẩu mới',
                    controller: _password,
                    validator: AuthValidators.newPassword,
                    enabled: !state.isSubmitting,
                    autofillHints: const [AutofillHints.newPassword],
                    helper: PasswordRequirements(controller: _password),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  PasswordTextField(
                    label: 'Nhập lại mật khẩu mới',
                    controller: _confirmation,
                    validator: (value) => AuthValidators.confirmation(_password.text, value),
                    enabled: !state.isSubmitting,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => submit(),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  LoadingButton(
                    label: 'Lưu mật khẩu mới',
                    loading: state.isSubmitting,
                    onPressed: submit,
                  ),
                  TextButton(
                    onPressed: state.isSubmitting ? null : widget.onCancel,
                    child: const Text('Quay lại đăng nhập'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
