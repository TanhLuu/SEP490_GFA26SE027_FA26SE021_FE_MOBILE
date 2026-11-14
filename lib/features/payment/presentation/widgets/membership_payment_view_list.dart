part of 'membership_payment_view.dart';

class _MembershipPaymentViewList extends StatelessWidget {
  const _MembershipPaymentViewList({
    required this.busy,
    required this.changedPrice,
    required this.cubit,
    required this.launchError,
    required this.pending,
    required this.operation,
    required this.amount,
    required this.invoice,
    required this.state,
    required this.suspended,
  });

  final bool busy;
  final bool changedPrice;
  final PaymentCubit cubit;
  final String? launchError;
  final bool pending;
  final String? operation;
  final num amount;
  final InvoiceRecord invoice;

  final PaymentState state;

  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final busy = this.busy;
    final changedPrice = this.changedPrice;
    final cubit = this.cubit;
    final launchError = this.launchError;
    final pending = this.pending;
    final operation = this.operation;
    final amount = this.amount;
    final invoice = this.invoice;
    final state = this.state;
    final suspended = this.suspended;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        const DLargeTitle('Thanh toán gói hội viên'),
        if (busy) const LinearProgressIndicator(),
        if (state.notice != null) InlineAlert(tone: AlertTone.success, message: state.notice!),
        if (state.failure != null)
          if (changedPrice)
            const InlineAlert(
              tone: AlertTone.warning,
              message:
                  'Số tiền trên hóa đơn đã khác thông tin vừa xem. Kiểm tra số tiền bên dưới rồi xác nhận thanh toán nếu đồng ý.',
            )
          else
            RecordError(
              failure: state.failure!,
              reload: cubit.load,
              message: workflowFailure(state.failure!),
            ),
        if (launchError != null) InlineAlert(tone: AlertTone.danger, message: launchError),
        if (suspended)
          const InlineAlert(
            tone: AlertTone.warning,
            message: 'Doanh nghiệp đang bị đình chỉ nên chưa thể bắt đầu thanh toán.',
          ),
        if (pending) ...[
          const SectionTitle('Khoản thanh toán của bạn'),
          MembershipPaymentViewPaymentViewContent(
            operation: operation,
            amount: amount,
            invoice: invoice,
            state: state,
          ),
          if (operation == 'CHANGE_PLAN')
            const Text(
              'Sau xác nhận thanh toán, gói mới bắt đầu ngay. Phần thời gian còn lại của gói cũ không hoàn tiền hoặc quy đổi.',
            ),
          if (state.hasUnsettledFunds)
            const InlineAlert(
              tone: AlertTone.warning,
              message: 'Đã ghi nhận tiền. Hệ thống đang đối soát; không chuyển thêm tiền.',
            ),
          const SizedBox(height: AppSpacing.s3),
          const Text(
            'PayOS · Chuyển khoản VietQR. Đóng trang PayOS để quay lại; kết quả sẽ được cập nhật tự động.',
          ),
          _MembershipPaymentViewContent(cubit: cubit, busy: busy, state: state),
        ] else if (!busy && state.member != null) ...[
          const SizedBox(height: AppSpacing.s4),
          const Text('Không có khoản thanh toán đang chờ.'),
          const SizedBox(height: AppSpacing.s3),
          FilledButton(
            onPressed: () => context.canPop()
                ? context.pop(true)
                : context.go('/memberships/detail/${cubit.membershipId}'),
            child: const Text('Quay lại gói hội viên'),
          ),
        ],
        TextButton(
          onPressed: busy ? null : () => context.push('/payments'),
          child: const Text('Xem lịch sử thanh toán'),
        ),
      ],
    );
  }
}
