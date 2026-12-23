import '../../../../core/utils/date_format.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/loading_button.dart';

import '../../domain/event_models.dart';

/// The price and the register action, pinned under the page while registration is open.
class EventJoinBar extends StatelessWidget {
  const EventJoinBar({super.key, required this.event, required this.busy, required this.onJoin});
  final EventDetail event;
  final bool busy;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        // The price keeps its own line: beside the button it broke mid-number on narrow phones.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  !event.paymentRequired
                      ? 'Miễn phí'
                      : event.feeAmount == null
                      ? 'Có thu phí'
                      : formatMoney(event.feeAmount!),
                  style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  event.paymentRequired
                      ? 'mỗi doanh nghiệp'
                      : event.visibility == 'PUBLIC'
                      ? 'sự kiện công khai'
                      : 'dành cho hội viên',
                  style: AppTypography.caption,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // A full event takes registrations on its waitlist: the button says so before it is pressed.
            LoadingButton(
              label: event.phaseAt(DateTime.now()) == EventPhase.full
                  ? 'Vào danh sách chờ'
                  : 'Đăng ký tham gia',
              loading: busy,
              onPressed: onJoin,
            ),
          ],
        ),
      ),
    ),
  );
}
