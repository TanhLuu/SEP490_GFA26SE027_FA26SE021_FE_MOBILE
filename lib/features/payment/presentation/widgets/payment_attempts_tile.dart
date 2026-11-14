part of 'membership_payment_view.dart';

class _MembershipPaymentViewContent extends StatelessWidget {
  const _MembershipPaymentViewContent({
    required this.cubit,
    required this.busy,
    required this.state,
  });

  final PaymentCubit cubit;
  final bool busy;

  final PaymentState state;

  @override
  Widget build(BuildContext context) {
    final cubit = this.cubit;
    final busy = this.busy;
    final state = this.state;
    return ExpansionTile(
      title: const Text('Các lần thanh toán'),
      onExpansionChanged: (open) {
        if (open && !state.historyLoaded) cubit.loadHistory();
      },
      children: [
        if (!state.historyLoaded)
          TextButton(
            onPressed: busy ? null : cubit.loadHistory,
            child: const Text('Tải các lần thanh toán'),
          ),
        for (final entry in state.attempts) ...[
          RecordFacts(
            row: entry.displayValues,
            fields: const {
              'createdAt': 'Khởi tạo lúc',
              'paidAt': 'Thanh toán lúc',
              'amount': 'Số tiền',
              'status': 'Trạng thái',
            },
          ),
          PayOsFacts(status: PaymentStatus(intent: entry)),
        ],
        if (state.historyLoaded && state.attempts.isEmpty)
          const Text('Chưa có lần thanh toán nào.'),
        if (state.status?.intent.hasValues == true) PayOsFacts(status: state.status!),
      ],
    );
  }
}
