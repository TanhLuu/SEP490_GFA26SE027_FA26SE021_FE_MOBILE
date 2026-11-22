part of 'membership_payment_view.dart';

class _PaymentAttemptsTile extends StatelessWidget {
  const _PaymentAttemptsTile({required this.bloc, required this.busy, required this.state});

  final PaymentBloc bloc;
  final bool busy;
  final PaymentState state;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: const Text('Các lần thanh toán'),
      onExpansionChanged: (open) {
        if (open && !state.historyLoaded) bloc.add(const PaymentLoadHistoryRequested());
      },
      children: [
        if (!state.historyLoaded)
          TextButton(
            onPressed: busy ? null : () => bloc.add(const PaymentLoadHistoryRequested()),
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
