import '../../domain/verification_case.dart';
import '../../domain/verification_case_view.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/confirm_sheet.dart';

import '../bloc/verification_cubit.dart';

import 'verification_case_card.dart';

class VerificationCaseCardContent extends StatelessWidget {
  const VerificationCaseCardContent({
    super.key,
    required this.awaiting,
    required this.state,
    required this.cubit,
    required this.view,
    required this.kind,
    required this.item,
    required this.widget,
    required this.status,
  });

  final bool awaiting;
  final VerificationState state;
  final VerificationCubit cubit;
  final VerificationCaseView view;
  final String kind;
  final VerificationCase item;
  final VerificationCaseCard widget;
  final String status;

  @override
  Widget build(BuildContext context) {
    final awaiting = this.awaiting;
    final state = this.state;
    final cubit = this.cubit;
    final view = this.view;
    final kind = this.kind;
    final item = this.item;
    final widget = this.widget;
    final status = this.status;
    return Wrap(
      spacing: AppSpacing.s2,
      children: [
        if (awaiting)
          FilledButton(
            onPressed: state.writable ? () => cubit.submit(view) : null,
            child: Text(
              kind == 'CHANGE_REQUEST'
                  ? (item.submittedAt == null ? 'Gửi duyệt' : 'Gửi duyệt lại')
                  : (item.submittedAt == null ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ'),
            ),
          ),
        if (awaiting && kind == 'CHANGE_REQUEST')
          OutlinedButton(
            onPressed: state.writable ? widget.onEdit : null,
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
                      await cubit.cancel(view);
                    }
                  }
                : null,
            child: const Text('Hủy yêu cầu'),
          ),
      ],
    );
  }
}
