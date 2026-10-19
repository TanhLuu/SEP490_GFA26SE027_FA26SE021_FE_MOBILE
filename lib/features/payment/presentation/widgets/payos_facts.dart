import 'package:flutter/material.dart';
import '../../../../core/network/json_readers.dart';

class PayOsFacts extends StatelessWidget {
  const PayOsFacts({super.key, required this.status});
  final Json status;
  String _time(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'Chưa có dữ liệu';
    return parsed
        .toUtc()
        .add(const Duration(hours: 7))
        .toIso8601String()
        .substring(0, 19)
        .replaceFirst('T', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final intent = jsonObject(status['intent'] ?? <String, Object?>{});
    final invoice = jsonObject(status['invoice'] ?? <String, Object?>{});
    final details = jsonObject(intent['providerDetails'] ?? <String, Object?>{});
    if (intent['providerReference'] == null && invoice['invoiceNumber'] == null) {
      return const SizedBox.shrink();
    }
    final facts = <String, String>{
      if (intent['providerAmountPaid'] != null)
        'PayOS đã nhận': '${intent['providerAmountPaid']} đ',
      if (invoice['invoiceNumber'] != null) 'Mã hóa đơn': invoice['invoiceNumber'].toString(),
      if (intent['providerReference'] != null)
        'Mã đơn PayOS': intent['providerReference'].toString(),
      if (details['paymentLinkId'] != null) 'Mã link PayOS': details['paymentLinkId'].toString(),
      if (details['description'] != null) 'Nội dung chuyển tiền': details['description'].toString(),
      if (details['createdAt'] != null) 'Tạo link trên PayOS': _time(details['createdAt']),
      if (intent['expiresAt'] != null) 'Hạn thanh toán': _time(intent['expiresAt']),
      if (details['cancelledAt'] != null) 'Hủy trên PayOS': _time(details['cancelledAt']),
      if (intent['providerSyncedAt'] != null) 'Đồng bộ gần nhất': _time(intent['providerSyncedAt']),
    };
    return ExpansionTile(
      title: const Text('Thông tin đối chiếu PayOS'),
      children: [
        for (final fact in facts.entries)
          ListTile(title: Text(fact.key), subtitle: SelectableText(fact.value)),
        for (final transfer in jsonRows(details['transactions'] ?? []))
          ListTile(
            title: Text('Mã ngân hàng ${transfer['reference']}'),
            subtitle: Text('${transfer['amount']} đ · ${_time(transfer['occurredAt'])}'),
          ),
        const ListTile(subtitle: Text('Thời gian hiển thị theo giờ Việt Nam.')),
      ],
    );
  }
}
