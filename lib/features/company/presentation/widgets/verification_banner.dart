import 'package:flutter/material.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../bloc/verification_cubit.dart';

import '../pages/verification_page_helpers.dart';

/// Header notice on the company page while a reverification or change request is open.
class VerificationBanner extends StatelessWidget {
  const VerificationBanner({super.key, required this.state, required this.onOpen});
  final VerificationState state;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final reverification = state.openReverification;
    final change = state.open.where((view) => caseKind(view) == 'CHANGE_REQUEST').firstOrNull;
    if (reverification == null && change == null) return const SizedBox.shrink();
    final action = TextButton(onPressed: onOpen, child: const Text('Mở hồ sơ xác minh'));
    if (reverification != null) {
      final item = caseOf(reverification);
      final waiting = caseStatus(reverification) == 'AWAITING_OWNER';
      return InlineAlert(
        tone: reverification.overdue ? AlertTone.danger : AlertTone.warning,
        title: 'Yêu cầu xác minh lại',
        message: waiting
            ? 'Quản trị nền tảng yêu cầu nộp lại giấy tờ trước ${verificationDate(item.dueAt)}.'
            : 'Hồ sơ xác minh lại đã được nộp và đang chờ xem xét.',
        action: action,
      );
    }
    return InlineAlert(
      title: 'Yêu cầu thay đổi thông tin',
      message:
          '${verificationStatusLabels[caseStatus(change!)]}. Thông tin hiện tại được giữ nguyên cho đến khi được duyệt.',
      action: action,
    );
  }
}
