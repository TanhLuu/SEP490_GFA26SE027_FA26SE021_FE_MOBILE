import 'package:flutter/material.dart';
import '../../../../core/widgets/confirm_sheet.dart';

Future<bool> confirmInvitationAction(BuildContext context, String command) {
  final withdraw = command == 'withdraw';
  assert(withdraw || command == 'decline');
  return showConfirmSheet(
    context,
    title: withdraw ? 'Thu hồi lời mời kết nối?' : 'Từ chối lời mời kết nối?',
    message: withdraw
        ? 'Sau khi thu hồi, bạn cần chờ 15 phút để gửi lời mời mới cho doanh nghiệp này.'
        : 'Đối tác cần chờ 15 phút để gửi lời mời mới. Bạn vẫn có thể chủ động kết nối ngay.',
    confirmLabel: withdraw ? 'Thu hồi' : 'Từ chối',
  );
}
