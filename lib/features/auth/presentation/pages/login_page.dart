import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/auth_error_messages.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../auth_route_paths.dart';
import 'initial_password_form.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_form_cubits.dart';
import '../bloc/submission_cubit.dart';
import '../widgets/login_screen.dart';

const _noticeMessages = {
  LoginNotice.registered: 'Đăng ký thành công. Vui lòng xác thực email trước khi đăng nhập.',
  LoginNotice.emailVerified: 'Email đã được xác thực. Bạn có thể đăng nhập.',
  LoginNotice.passwordReset: 'Mật khẩu đã được đặt lại. Vui lòng đăng nhập bằng mật khẩu mới.',
};

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.notice});

  final LoginNotice? notice;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(
        repository: context.read<AuthRepository>(),
        session: context.read<SessionGateway>(),
      ),
      child: _LoginView(notice: notice),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView({this.notice});

  final LoginNotice? notice;

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<LoginCubit>().submit(email: _email.text, password: _password.text);
  }

  void _onSubmission(BuildContext context, SubmissionState<SignInOutcome> state) {
    if (state.status == SubmissionStatus.failure) _password.clear();
    final outcome = state.result;
    if (state.status != SubmissionStatus.success || outcome == null) return;
    final authBloc = context.read<AuthBloc>();
    switch (outcome) {
      case SignedIn(:final session):
        authBloc.add(AuthSessionEstablished(session));
      case MfaRequired(:final challenge):
        authBloc.add(AuthMfaChallengeStarted(challenge));
      case InitialPasswordRequired():
        _password.clear();
      case MfaEnrollmentOnWeb():
        _password.clear();
    }
  }

  Widget? _feedback(SubmissionState<SignInOutcome> state, AuthState auth) {
    final failure = state.failure;
    if (state.status == SubmissionStatus.failure && failure != null) {
      return InlineAlert(
        tone: AlertTone.danger,
        message: authFailureMessage(failure),
        action: failure.code == 'EMAIL_VERIFICATION_REQUIRED'
            ? TextButton(
                onPressed: () => context.push(
                  AuthRoutePaths.verifyEmail,
                  extra: AuthValidators.normalizeEmail(_email.text),
                ),
                child: const Text('Xác thực email'),
              )
            : null,
      );
    }
    if (state.result is MfaEnrollmentOnWeb) {
      return const InlineAlert(tone: AlertTone.warning, message: mfaEnrollmentOnWebMessage);
    }
    final notice = switch (auth.notice) {
      SignedOutNotice.sessionExpired => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      SignedOutNotice.signedOut => 'Bạn đã đăng xuất.',
      SignedOutNotice.securityChanged =>
        'Thông tin bảo mật đã thay đổi và mọi phiên đăng nhập đã kết thúc. Vui lòng đăng nhập lại.',
      null => _noticeMessages[widget.notice],
    };
    return notice == null ? null : InlineAlert(message: notice);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return BlocConsumer<LoginCubit, SubmissionState<SignInOutcome>>(
      listener: _onSubmission,
      builder: (context, state) {
        if (state.result case InitialPasswordRequired(:final challenge)) {
          return InitialPasswordForm(
            challenge: challenge,
            onCancel: () => context.read<LoginCubit>().reset(),
            onSuccess: () {
              _password.clear();
              context.go(AuthRoutePaths.login, extra: LoginNotice.passwordReset);
              context.read<LoginCubit>().reset();
            },
          );
        }
        final feedback = _feedback(state, auth);
        return _LoginViewContent(
          formKey: _formKey,
          feedback: feedback,
          email: _email,
          passwordFocus: _passwordFocus,
          password: _password,
          state: state,
          submit: _submit,
        );
      },
    );
  }
}

class _LoginViewContent extends StatelessWidget {
  const _LoginViewContent({
    required this.formKey,
    required this.feedback,
    required this.email,
    required this.passwordFocus,
    required this.password,
    required this.state,
    required this.submit,
  });

  final GlobalKey<FormState> formKey;
  final Widget? feedback;
  final TextEditingController email;
  final FocusNode passwordFocus;
  final TextEditingController password;

  final SubmissionState<SignInOutcome> state;

  final void Function() submit;

  @override
  Widget build(BuildContext context) {
    final formKey = this.formKey;
    final feedback = this.feedback;
    final email = this.email;
    final passwordFocus = this.passwordFocus;
    final password = this.password;
    final state = this.state;
    final submit = this.submit;
    return LoginScreen(
      title: 'Đăng nhập',
      subtitle: 'Chào mừng trở lại. Tiếp tục kết nối cùng cộng đồng doanh nghiệp.',
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Flexible(child: Text('Chưa có tài khoản?')),
          TextButton(
            onPressed: state.isSubmitting ? null : () => context.push(AuthRoutePaths.register),
            child: const Text('Đăng ký'),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (feedback != null) ...[feedback, const SizedBox(height: AppSpacing.s4)],
              AppTextField(
                label: 'Email',
                controller: email,
                isRequired: true,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                validator: AuthValidators.email,
                enabled: !state.isSubmitting,
                onFieldSubmitted: (_) => passwordFocus.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.s4),
              PasswordTextField(
                label: 'Mật khẩu',
                controller: password,
                focusNode: passwordFocus,
                validator: AuthValidators.loginPassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !state.isSubmitting,
                onFieldSubmitted: (_) => submit(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => context.push(AuthRoutePaths.forgotPassword),
                  child: const Text('Quên mật khẩu?'),
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              LoginActionSurface(
                child: LoadingButton(
                  label: state.isSubmitting ? 'Đang đăng nhập…' : 'Đăng nhập',
                  loading: state.isSubmitting,
                  onPressed: submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
