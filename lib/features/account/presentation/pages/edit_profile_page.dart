import '../../../../core/bloc/submission_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_screen.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/unsaved_changes.dart';
import '../../../auth/domain/auth_error_messages.dart';
import '../../../auth/domain/auth_validators.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/account_error_messages.dart';
import '../../domain/account_repository.dart';
import '../bloc/account_blocs.dart';
import '../widgets/settings_widgets.dart';

/// Edits the fields IAM `UpdateProfileRequest` owns: display name and phone. Email is read-only.
class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.select((AuthBloc bloc) => bloc.state.account);
    if (account == null) return const Scaffold();
    return BlocProvider(
      create: (context) => ProfileBloc(context.read<AccountRepository>()),
      child: _EditProfileView(account: account),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView({required this.account});

  final AuthAccount account;

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final _displayName = TextEditingController(text: widget.account.displayName);
  late final _phone = TextEditingController(text: widget.account.phone ?? '');

  bool get _dirty =>
      _displayName.text.trim() != widget.account.displayName.trim() ||
      _phone.text.trim() != (widget.account.phone ?? '').trim();

  @override
  void dispose() {
    _displayName.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
      ProfileSaveRequested(displayName: _displayName.text, phone: _phone.text),
    );
  }

  void _onSubmission(BuildContext context, SubmissionState<AuthAccount> state) {
    final updated = state.result;
    if (state.status != SubmissionStatus.success || updated == null) return;
    context.read<AuthBloc>().add(AuthAccountUpdated(updated));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã lưu thông tin hồ sơ.')));
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, SubmissionState<AuthAccount>>(
      listener: _onSubmission,
      builder: (context, state) {
        final failure = state.failure;
        final field = failure == null ? null : fieldForFailure(failure);
        String? serverError(AuthField target) =>
            field == target && failure != null ? accountFailureMessage(failure) : null;
        final busy = state.isSubmitting;

        return UnsavedChanges(
          dirty: _dirty && state.status != SubmissionStatus.success,
          child: FormScreen(
            appBarTitle: 'Hồ sơ cá nhân',
            title: 'Thông tin cá nhân',
            subtitle: 'Email đăng nhập không thể thay đổi tại đây.',
            child: Form(
              key: _formKey,
              onChanged: () => setState(() {}),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure != null && field == null) ...[
                    InlineAlert(tone: AlertTone.danger, message: accountFailureMessage(failure)),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  AppTextField(
                    label: 'Họ và tên',
                    controller: _displayName,
                    isRequired: true,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    validator: AuthValidators.displayName,
                    errorText: serverError(AuthField.displayName),
                    enabled: !busy,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  AppTextField(
                    label: 'Số điện thoại',
                    controller: _phone,
                    maxLength: 10,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    textInputAction: TextInputAction.done,
                    validator: AuthValidators.phone,
                    errorText: serverError(AuthField.phone),
                    helper: const Text('Không bắt buộc. Để trống để xóa.'),
                    enabled: !busy,
                    onFieldSubmitted: (_) => _save(),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  DetailRow(label: 'Email', value: widget.account.email),
                  DetailRow(
                    label: 'Xác thực email',
                    value: formatDateTime(widget.account.emailVerifiedAt),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  LoadingButton(label: 'Lưu thay đổi', loading: busy, onPressed: _save),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
