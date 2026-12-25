import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/sign_in_outcome.dart';
import '../bloc/mfa_bloc.dart';
import '../../../../core/bloc/submission_bloc.dart';

/// Login-time MFA verification with a TOTP code or a one-time recovery code.
class MfaPage extends StatelessWidget {
  const MfaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final challenge = context.select((AuthBloc bloc) => bloc.state.challenge);
    // The router leaves this screen as soon as the challenge disappears.
    if (challenge == null) return const SizedBox.shrink();
    return BlocProvider(
      create: (context) => MfaBloc(
        repository: context.read<AuthRepository>(),
        session: context.read<SessionGateway>(),
      ),
      child: _MfaView(challenge: challenge),
    );
  }
}

class _MfaView extends StatefulWidget {
  const _MfaView({required this.challenge});

  final MfaChallenge challenge;

  @override
  State<_MfaView> createState() => _MfaViewState();
}

class _MfaViewState extends State<_MfaView> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _useRecoveryCode = false;
  bool _showLostHelp = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _cancel() => context.read<AuthBloc>().add(const AuthMfaChallengeCancelled());

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final bloc = context.read<MfaBloc>();
    if (_useRecoveryCode) {
      bloc.add(MfaVerifyRecoveryCodeRequested(widget.challenge, _code.text.trim().toUpperCase()));
    } else {
      bloc.add(MfaVerifyCodeRequested(widget.challenge, _code.text.trim()));
    }
  }

  void _onSubmission(BuildContext context, SubmissionState<SignInOutcome> state) {
    if (state.status == SubmissionStatus.failure) _code.clear();
    if (state.result case SignedIn(:final session)) {
      context.read<AuthBloc>().add(AuthSessionEstablished(session));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: BlocConsumer<MfaBloc, SubmissionState<SignInOutcome>>(
        listener: _onSubmission,
        builder: (context, state) {
          final failure = state.failure;
          final terminal = failure != null && terminalChallengeCodes.contains(failure.code);
          final busy = state.isSubmitting;
          return FormScreen(
            signedOut: true,
            title: 'Xác thực hai lớp',
            subtitle: _useRecoveryCode
                ? 'Nhập một mã khôi phục chưa sử dụng.'
                : 'Nhập mã 6 số từ ứng dụng xác thực để hoàn tất đăng nhập.',
            footer: TextButton(
              onPressed: busy ? null : _cancel,
              child: const Text('Quay lại đăng nhập'),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure != null) ...[
                    InlineAlert(tone: AlertTone.danger, message: authFailureMessage(failure)),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  if (_useRecoveryCode)
                    AppTextField(
                      key: const ValueKey('recovery-code'),
                      label: 'Mã khôi phục',
                      controller: _code,
                      isRequired: true,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      validator: AuthValidators.recoveryCode,
                      enabled: !busy && !terminal,
                      onFieldSubmitted: (_) => _submit(),
                    )
                  else
                    _MfaCodeField(code: _code, busy: busy, terminal: terminal, submit: _submit),
                  const SizedBox(height: AppSpacing.s6),
                  if (terminal)
                    LoadingButton(label: 'Đăng nhập lại', onPressed: _cancel)
                  else
                    LoadingButton(label: 'Xác minh', loading: busy, onPressed: _submit),
                  if (widget.challenge.allowsRecoveryCode && !terminal) ...[
                    const SizedBox(height: AppSpacing.s2),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              _useRecoveryCode = !_useRecoveryCode;
                              _code.clear();
                              context.read<MfaBloc>().add(const MfaResetRequested());
                            }),
                      child: Text(
                        _useRecoveryCode ? 'Dùng mã từ ứng dụng xác thực' : 'Dùng mã khôi phục',
                      ),
                    ),
                  ],
                  TextButton(
                    onPressed: () => setState(() => _showLostHelp = !_showLostHelp),
                    child: const Text('Mất cả điện thoại và mã khôi phục?'),
                  ),
                  if (_showLostHelp)
                    const InlineAlert(
                      tone: AlertTone.info,
                      message:
                          'Hãy liên hệ quản trị viên BizConnect để được đặt lại xác thực hai lớp. '
                          'Bạn sẽ nhận mật khẩu tạm qua email, dùng nó để đăng nhập và đặt mật khẩu mới.',
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MfaCodeField extends StatelessWidget {
  const _MfaCodeField({
    required this.code,
    required this.busy,
    required this.terminal,
    required this.submit,
  });

  final TextEditingController code;
  final bool busy;
  final bool terminal;
  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      key: const ValueKey('totp-code'),
      label: 'Mã xác thực 6 số',
      controller: code,
      isRequired: true,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: 6,
      textInputAction: TextInputAction.done,
      validator: AuthValidators.totpCode,
      enabled: !busy && !terminal,
      onFieldSubmitted: (_) => submit(),
    );
  }
}
