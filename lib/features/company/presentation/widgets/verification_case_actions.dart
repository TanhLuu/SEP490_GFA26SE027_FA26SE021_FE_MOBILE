import '../../domain/verification_case.dart';
import '../../domain/verification_case_view.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/confirm_sheet.dart';

import '../bloc/verification_bloc.dart';

class VerificationCaseActions extends StatelessWidget {
  const VerificationCaseActions({
    super.key,
    required this.awaiting,
    required this.state,
    required this.bloc,
    required this.view,
    required this.kind,
    required this.item,
    required this.onEdit,
    required this.status,
  });

  final bool awaiting;
  final VerificationState state;
  final VerificationBloc bloc;
  final VerificationCaseView view;
  final String kind;
  final VerificationCase item;
  final VoidCallback onEdit;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.s2,
      children: [
        if (awaiting)
          FilledButton(
            onPressed: state.writable ? () => bloc.ask(VerificationSubmitted(view)) : null,
            child: Text(
              kind == 'CHANGE_REQUEST'
                  ? (item.submittedAt == null ? 'Gửi duyệt' : 'Gửi duyệt lại')
                  : (item.submittedAt == null ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ'),
            ),
          ),
        if (awaiting && kind == 'CHANGE_REQUEST')
          OutlinedButton(
            onPressed: state.writable ? onEdit : null,
            child: const Text('Sửa yêu cầu'),
          ),
        if (kind == 'CHANGE_REQUEST' &&
            (status == 'AWAITING_OWNER' || status == 'SUBMITTED' || status == 'UNDER_REVIEW'))
          TextButton(
            onPressed: state.writable
                ? () async {
                    if (await showConfirmSheet(
                      context,
                      title: 'Hủy yêu cầu',
                      message: 'Hủy yêu cầu thay đổi thông tin này?',
                      confirmLabel: 'Hủy yêu cầu',
                    )) {
                      await bloc.ask(VerificationCancelRequested(view));
                    }
                  }
                : null,
            child: const Text('Hủy yêu cầu'),
          ),
      ],
    );
  }
}
