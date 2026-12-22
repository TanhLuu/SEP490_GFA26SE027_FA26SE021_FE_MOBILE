import 'package:flutter/material.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../bloc/verification_bloc.dart';

import '../pages/verification_page_helpers.dart';

/// Header notice on the company page while a reverification or change request is open.
class VerificationBanner extends StatelessWidget {
  const VerificationBanner({
    super.key,
    required this.state,
    required this.onOpen,
    this.suspended = false,
  });
  final bool suspended;
  final VerificationState state;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final reverification = state.openReverification;
    final change = state.open.where((view) => caseKind(view) == 'CHANGE_REQUEST').firstOrNull;
    if (reverification == null && change == null) return const SizedBox.shrink();
    final action = TextButton(onPressed: onOpen, child: const Text('Mở hồ sơ xác minh'));
    if (reverification != null && reverification.selfSubmitted) {
      return InlineAlert(
        title: verificationTitle(reverification),
        message: [
          verificationStatusLabel(reverification),
          ?verificationDeadline(reverification),
        ].join('. '),
        action: action,
      );
    }
    if (reverification != null) {
      final item = caseOf(reverification);
      final waiting = caseStatus(reverification) == 'AWAITING_OWNER';
      return InlineAlert(
        tone: reverification.overdue && item.enforced ? AlertTone.danger : AlertTone.warning,
        title: 'Yêu cầu xác minh lại',
        message: [
          if (waiting) 'Quản trị nền tảng yêu cầu bổ sung giấy tờ.',
          if (verificationDeadline(reverification) case final deadline?) '$deadline.',
          if (item.suspendedByCase)
            waiting
                ? suspendedByRequestMessage
                : 'Doanh nghiệp tự hoạt động lại khi hồ sơ được duyệt.'
          else if (waiting && !reverification.overdue && !suspended)
            item.enforced
                ? 'Quá hạn hoặc bị từ chối, doanh nghiệp sẽ bị tạm đình chỉ.'
                : 'Không nộp sẽ không bị tạm đình chỉ.',
        ].join(' '),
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
