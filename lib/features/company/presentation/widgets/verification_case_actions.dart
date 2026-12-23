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

  Future<void> _submit(BuildContext context, String label) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmSheet(
      context,
      title: '$label?',
      message: 'BizConnect sẽ xem xét. Trong lúc chờ kết quả, bạn không sửa được nội dung đã gửi.',
      confirmLabel: label,
      danger: false,
    );
    if (!confirmed) return;
    // Read again: the card may have changed while the question was open.
    final fresh = bloc.state.open
        .where((entry) => entry.record.caseId == view.record.caseId)
        .firstOrNull;
    if (fresh != null && await bloc.ask(VerificationSubmitted(fresh))) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã gửi. BizConnect sẽ thông báo khi có kết quả.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final submit = kind == 'CHANGE_REQUEST'
        ? (item.submittedAt == null ? 'Gửi duyệt' : 'Gửi duyệt lại')
        : (item.submittedAt == null ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ');
    final cancel = view.selfSubmitted ? 'Hủy bổ sung' : 'Hủy yêu cầu';
    return Wrap(
      spacing: AppSpacing.s2,
      children: [
        if (awaiting)
          FilledButton(
            onPressed: state.writable ? () => _submit(context, submit) : null,
            child: Text(submit),
          ),
        if (awaiting && kind == 'CHANGE_REQUEST')
          OutlinedButton(
            onPressed: state.writable ? onEdit : null,
            child: const Text('Sửa yêu cầu'),
          ),
        if ((kind == 'CHANGE_REQUEST' || view.selfSubmitted) &&
            (status == 'AWAITING_OWNER' || status == 'SUBMITTED' || status == 'UNDER_REVIEW'))
          TextButton(
            onPressed: state.writable
                ? () async {
                    if (await showConfirmSheet(
                      context,
                      title: cancel,
                      message: view.selfSubmitted
                          ? 'Hồ sơ đang mở được đóng. Giấy tờ đã duyệt trước đó vẫn có hiệu lực; bạn có thể bổ sung lại bất cứ lúc nào.'
                          : 'Hủy yêu cầu thay đổi thông tin này?',
                      confirmLabel: cancel,
                    )) {
                      await bloc.ask(VerificationCancelRequested(view));
                    }
                  }
                : null,
            child: Text(cancel),
          ),
      ],
    );
  }
}
