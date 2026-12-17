import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../community/domain/community_messages.dart';

import '../bloc/venue_check_in_bloc.dart';

import '../pages/event_pages_helpers.dart';

/// Self check-in: the member scans the rotating venue QR the organizer shows at the event.
class EventVenueScanSection extends StatelessWidget {
  const EventVenueScanSection({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<VenueCheckInBloc, VenueCheckInState>(
    builder: (context, state) {
      final bloc = context.read<VenueCheckInBloc>();
      final message = switch (state.outcome) {
        VenueCheckInOutcome.checkedIn => (AlertTone.success, 'Điểm danh thành công.'),
        VenueCheckInOutcome.alreadyCheckedIn => (
          AlertTone.info,
          'Doanh nghiệp đã được điểm danh trước đó.',
        ),
        VenueCheckInOutcome.notVenueCode => (
          AlertTone.warning,
          'Đây không phải mã QR điểm danh sự kiện của BizConnect.',
        ),
        VenueCheckInOutcome.otherEvent => (
          AlertTone.warning,
          'Mã QR này thuộc sự kiện khác. Hãy quét mã tại sự kiện bạn đang xem.',
        ),
        null when state.failure != null => (
          AlertTone.danger,
          communityMessage(state.failure!, eventVenueCopy),
        ),
        null => null,
      };
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.outcome != VenueCheckInOutcome.checkedIn &&
                state.outcome != VenueCheckInOutcome.alreadyCheckedIn) ...[
              const Text('Quét mã QR ban tổ chức chiếu để ghi nhận tham dự.'),
              const SizedBox(height: AppSpacing.s2),
              LoadingButton(
                label: 'Quét QR tại sự kiện',
                loading: state.busy,
                onPressed: () async {
                  final scanned = await QrScanner.scan(
                    context,
                    title: 'Quét QR điểm danh',
                    hint: 'Hướng camera vào mã QR ban tổ chức đang chiếu tại sự kiện.',
                  );
                  if (!context.mounted || bloc.isClosed) return;
                  await bloc.ask(VenueCheckInSubmitted(scanned));
                },
              ),
            ],
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s2),
                child: InlineAlert(tone: message.$1, message: message.$2),
              ),
          ],
        ),
      );
    },
  );
}
