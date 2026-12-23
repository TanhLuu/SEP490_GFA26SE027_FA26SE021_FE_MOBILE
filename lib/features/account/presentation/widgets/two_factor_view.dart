import 'totp_setup_instructions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/domain/auth_validators.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/account_error_messages.dart';
import '../../domain/account_models.dart';

import '../bloc/account_blocs.dart';
import 'recovery_codes_view.dart';
import 'settings_widgets.dart';
import 'two_factor_status_card.dart';

class TwoFactorView extends StatefulWidget {
  const TwoFactorView({super.key});

  @override
  State<TwoFactorView> createState() => _TwoFactorViewState();
}

class _TwoFactorViewState extends State<TwoFactorView> {
  final _password = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _endSession() => context.read<AuthBloc>().add(const AuthSecurityChangeSignedOut());

  void _onState(BuildContext context, TwoFactorState state) {
    if (state.signedOutRequired) _endSession();
  }

  /// Validates and clears the password before calling [action]; secrets never outlive the call.
  void _withPassword(void Function(String password) action) {
    final error = AuthValidators.loginPassword(_password.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final password = _password.text;
    _password.clear();
    FocusScope.of(context).unfocus();
    action(password);
  }

  void _withCode(void Function(String code) action) {
    final error = AuthValidators.totpCode(_code.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final code = _code.text.trim();
    _code.clear();
    FocusScope.of(context).unfocus();
    action(code);
  }

  Future<void> _disable(TwoFactorBloc bloc) async {
    // The password comes first: asking to confirm and then refusing would be a dead end.
    if (AuthValidators.loginPassword(_password.text) case final error?) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final confirmed = await showConfirmSheet(
      context,
      title: 'Tắt xác thực hai lớp?',
      message: 'Tài khoản sẽ kém an toàn hơn. Mọi phiên đăng nhập sẽ kết thúc.',
      confirmLabel: 'Tắt xác thực hai lớp',
    );
    if (confirmed && mounted) {
      _withPassword((value) => bloc.add(TwoFactorDisableRequested(value)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dLargeTitleBar('Xác thực hai lớp'),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: BlocConsumer<TwoFactorBloc, TwoFactorState>(
            listener: _onState,
            builder: (context, state) {
              final bloc = context.read<TwoFactorBloc>();
              return ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  if (state.failure != null && !state.needsReverify) ...[
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: accountFailureMessage(state.failure!),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  ..._content(context, state, bloc),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, TwoFactorState state, TwoFactorBloc bloc) {
    final codes = state.codes;
    if (codes != null) {
      return [
        RecoveryCodesView(
          codes: codes,
          onDone: codes.requiresReauthentication
              ? _endSession
              : () => bloc.add(const TwoFactorDismissCodesRequested()),
        ),
      ];
    }
    final setup = state.setup;
    if (setup != null) {
      if (state.needsReverify) return _reverifyStep(state, bloc);
      return _setupStep(setup, state, bloc);
    }
    if (state.loading && state.status == null) return const [ListStateView.loading()];
    final status = state.status;
    if (status == null) {
      return [
        ListStateView.message(
          icon: Icons.cloud_off_outlined,
          message: state.loadFailure == null
              ? 'Không thể tải trạng thái xác thực hai lớp.'
              : accountFailureMessage(state.loadFailure!),
          onRetry: () => bloc.add(const TwoFactorLoadRequested()),
        ),
      ];
    }
    return [
      TwoFactorStatusCard(status: status),
      const SizedBox(height: AppSpacing.s6),
      if (state.needsReverify) ...[
        ..._reverifyStep(state, bloc),
        const SizedBox(height: AppSpacing.s6),
      ],
      if (!status.enabled) ..._enableStep(state, bloc) else ..._manageStep(status, state, bloc),
    ];
  }

  Widget _passwordField(bool busy) => PasswordTextField(
    label: 'Mật khẩu hiện tại',
    controller: _password,
    autofillHints: const [AutofillHints.password],
    textInputAction: TextInputAction.done,
    enabled: !busy,
  );

  Widget _codeField(bool busy) => AppTextField(
    label: 'Mã xác thực 6 số',
    controller: _code,
    isRequired: true,
    keyboardType: TextInputType.number,
    autofillHints: const [AutofillHints.oneTimeCode],
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: 6,
    textInputAction: TextInputAction.done,
    enabled: !busy,
  );

  List<Widget> _enableStep(TwoFactorState state, TwoFactorBloc bloc) => [
    const SettingsSectionLabel('Bật xác thực hai lớp'),
    Text(
      'Nhập mật khẩu để bắt đầu. Bạn cần một ứng dụng xác thực (ví dụ Google Authenticator hoặc '
      'Microsoft Authenticator).',
      style: AppTypography.bodyMedium,
    ),
    const SizedBox(height: AppSpacing.s4),
    _passwordField(state.busy),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: 'Bắt đầu thiết lập',
      loading: state.busy,
      onPressed: () => _withPassword((value) => bloc.add(TwoFactorStartSetupRequested(value))),
    ),
  ];

  List<Widget> _setupStep(TotpSetup setup, TwoFactorState state, TwoFactorBloc bloc) => [
    TotpSetupInstructions(setup: setup),
    const SizedBox(height: AppSpacing.s6),
    _codeField(state.busy),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: state.replacingAuthenticator ? 'Xác nhận thay ứng dụng' : 'Xác nhận và bật',
      loading: state.busy,
      onPressed: () => _withCode((value) => bloc.add(TwoFactorConfirmRequested(value))),
    ),
    const SizedBox(height: AppSpacing.s2),
    TextButton(
      onPressed: state.busy
          ? null
          : () {
              _code.clear();
              bloc.add(const TwoFactorCancelSetupRequested());
            },
      child: const Text('Hủy thiết lập'),
    ),
  ];

  List<Widget> _reverifyStep(TwoFactorState state, TwoFactorBloc bloc) => [
    const InlineAlert(
      tone: AlertTone.warning,
      message:
          'Vui lòng xác minh lại bằng mã từ ứng dụng xác thực. Sau khi xác minh, hãy thực hiện lại thao tác.',
    ),
    if (state.failure case final failure? when failure.code != 'MFA_REAUTHENTICATION_REQUIRED') ...[
      const SizedBox(height: AppSpacing.s3),
      InlineAlert(tone: AlertTone.danger, message: accountFailureMessage(failure)),
    ],
    const SizedBox(height: AppSpacing.s4),
    _codeField(state.busy),
    const SizedBox(height: AppSpacing.s3),
    LoadingButton(
      label: 'Xác minh',
      loading: state.busy,
      onPressed: () => _withCode((value) => bloc.add(TwoFactorReverifyRequested(value))),
    ),
  ];

  List<Widget> _manageStep(MfaStatus status, TwoFactorState state, TwoFactorBloc bloc) => [
    const SettingsSectionLabel('Quản lý'),
    _passwordField(state.busy),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: 'Thay ứng dụng xác thực',
      variant: LoadingButtonVariant.outline,
      loading: state.busy,
      onPressed: () => _withPassword((value) => bloc.add(TwoFactorStartResetRequested(value))),
    ),
    const SizedBox(height: AppSpacing.s3),
    Text(
      'Ứng dụng cũ vẫn có hiệu lực đến khi xác nhận ứng dụng mới. Sau đó bạn cần đăng nhập lại.',
      style: AppTypography.caption,
    ),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: 'Tạo mã khôi phục (dự phòng) mới',
      variant: LoadingButtonVariant.outline,
      loading: state.busy,
      onPressed: () => _withPassword((value) => bloc.add(TwoFactorRegenerateRequested(value))),
    ),
    const SizedBox(height: AppSpacing.s2),
    Text(
      'Mã khôi phục chỉ hiện một lần khi tạo. BizConnect không giữ bản đọc được nên không thể xem '
      'lại. Nếu làm mất hoặc gần hết mã, hãy tạo bộ mới: bộ cũ sẽ hết hiệu lực.',
      style: AppTypography.caption,
    ),
    const SizedBox(height: AppSpacing.s3),
    if (status.requiredByPolicy)
      const InlineAlert(
        message: 'Tài khoản của bạn bắt buộc sử dụng xác thực hai lớp nên không thể tắt.',
      )
    else
      TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: state.busy ? null : () => _disable(bloc),
        child: const Text('Tắt xác thực hai lớp'),
      ),
  ];
}
