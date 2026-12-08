import 'package:bizconnect_mobile/features/payment/payment_api.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import '../../../community/domain/community_messages.dart';

import '../bloc/event_fee_payment_bloc.dart';

import '../pages/event_pages_helpers.dart';

/// Paid event: pay the registration's Billing invoice through the configured gateway (PayOS).
class EventFeePaymentSection extends StatefulWidget {
  const EventFeePaymentSection({super.key});
  @override
  State<EventFeePaymentSection> createState() => _EventFeePaymentSectionState();
}

class _EventFeePaymentSectionState extends State<EventFeePaymentSection>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<EventFeePaymentBloc>();
    if (state == AppLifecycleState.resumed && bloc.state.started && !bloc.state.busy) {
      bloc.add(const EventFeePaymentCheckRequested());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<EventFeePaymentBloc, EventFeePaymentState>(
    builder: (context, state) {
      final bloc = context.read<EventFeePaymentBloc>();
      final payUrl = state.payUrl;
      final status = switch (state.intentStatus) {
        'VOID' =>
          'Thanh toán đã hủy. Đăng ký đang được cập nhật; bạn có thể đăng ký lại khi còn chỗ.',
        'SUCCEEDED' => 'Đã thanh toán. Đăng ký sẽ được xác nhận trong giây lát.',
        'PENDING' || 'CREATED' => 'Đang chờ cổng thanh toán xác nhận.',
        'FAILED' || 'CANCELLED' || 'EXPIRED' => 'Lần thanh toán trước không thành công.',
        _ => null,
      };
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status != null) Text(status, style: AppTypography.caption),
            if (state.paymentStatus != null) PayOsFacts(status: state.paymentStatus!),
            if (state.requiresReconciliation)
              const Text('PayOS đã ghi nhận tiền. Khoản thanh toán đang chờ đối soát.'),
            if (!state.paid && !state.closed && !state.requiresReconciliation)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s2),
                child: Text(
                  'Phí được chuyển trực tiếp cho hiệp hội và không được hoàn qua BizConnect. '
                  'Nếu sự kiện bị hủy, vui lòng liên hệ hiệp hội về khoản phí.',
                  style: AppTypography.caption,
                ),
              ),
            if (!state.paid && !state.closed && !state.requiresReconciliation && payUrl == null)
              LoadingButton(
                label: 'Thanh toán phí tham dự',
                loading: state.busy,
                onPressed: () => bloc.add(EventFeePaymentPayRequested()),
              ),
            if (payUrl != null && !state.paid && !state.closed && !state.requiresReconciliation)
              FilledButton(
                onPressed: () async {
                  await bloc.ask(EventFeePaymentPayRequested());
                  final verified = bloc.state.payUrl;
                  if (verified != null) {
                    // PayOS opens in a Custom Tab over the app, like membership payments.
                    await launchUrl(Uri.parse(verified), mode: LaunchMode.inAppBrowserView);
                  }
                },
                child: const Text('Mở trang thanh toán'),
              ),
            if (state.started && !state.paid && !state.closed)
              TextButton(
                onPressed: state.busy
                    ? null
                    : () => bloc.add(const EventFeePaymentCheckRequested()),
                child: const Text('Tôi đã thanh toán — kiểm tra lại'),
              ),
            if (state.failure != null)
              InlineAlert(
                tone: AlertTone.danger,
                message: communityMessage(state.failure!, eventFeeCopy),
              ),
          ],
        ),
      );
    },
  );
}
