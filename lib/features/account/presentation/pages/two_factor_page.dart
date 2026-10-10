import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/domain/auth_validators.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/account_error_messages.dart';
import '../../domain/account_models.dart';
import '../../domain/account_repository.dart';
import '../bloc/account_cubits.dart';
import '../widgets/recovery_codes_view.dart';
import '../widgets/settings_widgets.dart';

/// TOTP self-service following the IAM lifecycle: setup (password) → confirm (code) → recovery
/// codes; regenerate codes or disable (password + recent MFA). Enabling or disabling revokes every
/// session in IAM, so the app then returns to login.
class TwoFactorPage extends StatelessWidget {
  const TwoFactorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TwoFactorCubit(context.read<AccountRepository>())..load(),
      child: const _TwoFactorView(),
    );
  }
}

class _TwoFactorView extends StatefulWidget {
  const _TwoFactorView();

  @override
  State<_TwoFactorView> createState() => _TwoFactorViewState();
}

class _TwoFactorViewState extends State<_TwoFactorView> {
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

  Future<void> _disable(TwoFactorCubit cubit) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Tắt xác thực hai lớp?',
      message: 'Tài khoản sẽ kém an toàn hơn. Mọi phiên đăng nhập sẽ kết thúc.',
      confirmLabel: 'Tắt xác thực hai lớp',
    );
    if (confirmed) _withPassword(cubit.disable);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Xác thực hai lớp')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: BlocConsumer<TwoFactorCubit, TwoFactorState>(
            listener: _onState,
            builder: (context, state) {
              final cubit = context.read<TwoFactorCubit>();
              return ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (state.failure != null && !state.needsReverify) ...[
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: accountFailureMessage(state.failure!),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  ..._content(context, state, cubit),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, TwoFactorState state, TwoFactorCubit cubit) {
    final codes = state.codes;
    if (codes != null) {
      return [
        RecoveryCodesView(
          codes: codes,
          onDone: codes.requiresReauthentication ? _endSession : cubit.dismissCodes,
        ),
      ];
    }
    final setup = state.setup;
    if (setup != null) {
      if (state.needsReverify) return _reverifyStep(state, cubit);
      return _setupStep(setup, state, cubit);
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
          onRetry: cubit.load,
        ),
      ];
    }
    return [
      _StatusCard(status: status),
      const SizedBox(height: AppSpacing.s6),
      if (state.needsReverify) ...[
        ..._reverifyStep(state, cubit),
        const SizedBox(height: AppSpacing.s6),
      ],
      if (!status.enabled) ..._enableStep(state, cubit) else ..._manageStep(status, state, cubit),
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

  List<Widget> _enableStep(TwoFactorState state, TwoFactorCubit cubit) => [
    const SettingsSectionLabel('Bật xác thực hai lớp'),
    const Text(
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
      onPressed: () => _withPassword(cubit.startSetup),
    ),
  ];

  List<Widget> _setupStep(TotpSetup setup, TwoFactorState state, TwoFactorCubit cubit) => [
    const SettingsSectionLabel('Thêm tài khoản vào ứng dụng xác thực'),
    const Text(
      'Trong ứng dụng xác thực, chọn nhập khóa thủ công và dùng khóa bên dưới.',
      style: AppTypography.bodyMedium,
    ),
    const SizedBox(height: AppSpacing.s4),
    DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.inputFill, borderRadius: AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tài khoản: ${setup.accountName}', style: AppTypography.caption),
            const SizedBox(height: AppSpacing.s2),
            SelectableText(
              setup.manualKey.replaceAllMapped(RegExp('.{4}'), (m) => '${m[0]} ').trim(),
              style: AppTypography.bodySemiBold.copyWith(fontFamily: 'monospace'),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: AppSpacing.s3),
    LoadingButton(
      label: 'Sao chép khóa',
      variant: LoadingButtonVariant.outline,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(ClipboardData(text: setup.manualKey));
        messenger.showSnackBar(const SnackBar(content: Text('Đã sao chép khóa.')));
      },
    ),
    const SizedBox(height: AppSpacing.s6),
    _codeField(state.busy),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: state.replacingAuthenticator ? 'Xác nhận thay ứng dụng' : 'Xác nhận và bật',
      loading: state.busy,
      onPressed: () => _withCode(cubit.confirm),
    ),
    const SizedBox(height: AppSpacing.s2),
    TextButton(
      onPressed: state.busy
          ? null
          : () {
              _code.clear();
              cubit.cancelSetup();
            },
      child: const Text('Hủy thiết lập'),
    ),
  ];

  List<Widget> _reverifyStep(TwoFactorState state, TwoFactorCubit cubit) => [
    InlineAlert(
      tone: AlertTone.warning,
      message:
          '${accountFailureMessage(state.failure!)} Sau khi xác minh, hãy thực hiện lại thao tác.',
    ),
    const SizedBox(height: AppSpacing.s4),
    _codeField(state.busy),
    const SizedBox(height: AppSpacing.s3),
    LoadingButton(
      label: 'Xác minh',
      loading: state.busy,
      onPressed: () => _withCode(cubit.reverify),
    ),
  ];

  List<Widget> _manageStep(MfaStatus status, TwoFactorState state, TwoFactorCubit cubit) => [
    const SettingsSectionLabel('Quản lý'),
    _passwordField(state.busy),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: 'Thay ứng dụng xác thực',
      variant: LoadingButtonVariant.outline,
      loading: state.busy,
      onPressed: () => _withPassword(cubit.startReset),
    ),
    const SizedBox(height: AppSpacing.s3),
    const Text(
      'Ứng dụng cũ vẫn có hiệu lực đến khi xác nhận ứng dụng mới. Sau đó bạn cần đăng nhập lại.',
      style: AppTypography.caption,
    ),
    const SizedBox(height: AppSpacing.s4),
    LoadingButton(
      label: 'Tạo lại mã khôi phục',
      variant: LoadingButtonVariant.outline,
      loading: state.busy,
      onPressed: () => _withPassword(cubit.regenerate),
    ),
    const SizedBox(height: AppSpacing.s3),
    if (status.requiredByPolicy)
      const InlineAlert(
        message: 'Tài khoản của bạn bắt buộc sử dụng xác thực hai lớp nên không thể tắt.',
      )
    else
      TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: state.busy ? null : () => _disable(cubit),
        child: const Text('Tắt xác thực hai lớp'),
      ),
  ];
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.status});

  final MfaStatus status;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      children: [
        ListTile(
          minTileHeight: 56,
          leading: Icon(
            status.enabled ? Icons.verified_user : Icons.gpp_maybe_outlined,
            color: status.enabled ? AppColors.success : AppColors.textMuted,
          ),
          title: Text(status.enabled ? 'Đang bật' : 'Chưa bật', style: AppTypography.bodySemiBold),
          subtitle: Text(
            status.enabled
                ? 'Ứng dụng xác thực (TOTP)'
                : 'Bật để bảo vệ tài khoản bằng mã từ ứng dụng xác thực.',
            style: AppTypography.caption,
          ),
        ),
        if (status.enabled) ...[
          DetailRow(label: 'Kích hoạt lúc', value: formatDateTime(status.verifiedAt)),
          DetailRow(label: 'Mã khôi phục còn lại', value: '${status.recoveryCodesRemaining}'),
        ],
      ],
    );
  }
}
