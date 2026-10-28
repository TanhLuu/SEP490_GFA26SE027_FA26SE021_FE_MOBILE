import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/membership_repository.dart';

class MembershipHistory extends StatefulWidget {
  const MembershipHistory({
    super.key,
    required this.companyId,
    required this.membershipId,
    this.suspended = false,
  });
  final String companyId, membershipId;
  final bool suspended;
  @override
  State<MembershipHistory> createState() => _MembershipHistoryState();
}

class _MembershipHistoryState extends State<MembershipHistory> {
  Future<List<Json>>? _history;
  void _load() {
    _history = context.read<MembershipRepository>().history(widget.companyId, widget.membershipId);
  }

  @override
  void initState() {
    super.initState();
    if (widget.suspended) _load();
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: const Icon(Icons.history_rounded),
    title: Text(widget.suspended ? 'Lý do tạm ngưng và lịch sử' : 'Lịch sử tham gia hiệp hội'),
    initiallyExpanded: widget.suspended,
    onExpansionChanged: (open) {
      if (open && _history == null) setState(_load);
    },
    children: [
      if (_history != null)
        FutureBuilder<List<Json>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(_load),
                child: const Text('Chưa tải được lịch sử. Thử lại'),
              );
            }
            final items = [...?snapshot.data]
              ..sort((a, b) => textOf(b, 'occurredAt').compareTo(textOf(a, 'occurredAt')));
            if (items.isEmpty) return const ListTile(title: Text('Chưa có lịch sử.'));
            return Column(
              children: items.map((item) {
                final instant = DateTime.tryParse(textOf(item, 'occurredAt'));
                final at = instant == null ? null : vietnamWallTime(instant);
                final date = at == null
                    ? 'Chưa có thời điểm'
                    : '${at.day}/${at.month}/${at.year} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
                final event = textOf(item, 'eventType');
                final title =
                    const {
                      'ACTIVATED': 'Kích hoạt hội viên',
                      'APPROVED_PENDING_FEE': 'Chấp nhận gia nhập',
                      'PACKAGE_PAID': 'Đã thanh toán gói',
                      'PACKAGE_TERM_STARTED': 'Bắt đầu kỳ gói đã trả trước',
                      'PACKAGE_APPLIED_IMMEDIATELY': 'Áp dụng gói ngay, kết thúc sớm kỳ cũ',
                      'SUSPENDED': 'Tạm ngưng hội viên',
                      'RESTORED': 'Khôi phục hội viên',
                      'TERMINATED': 'Chấm dứt tư cách hội viên',
                      'LEFT': 'Đã rời hiệp hội',
                      'PACKAGE_TERM_ENDED': 'Gói đã hết hạn',
                      'REJOINED_PENDING_FEE': 'Chấp nhận gia nhập lại',
                    }[event] ??
                    'Cập nhật hội viên';
                final reason = textOf(item, 'reason');
                return ListTile(
                  title: Text(title),
                  subtitle: Text(
                    '$date${['SUSPENDED', 'TERMINATED'].contains(event) && reason.isNotEmpty ? '\nLý do: $reason' : ''}',
                  ),
                );
              }).toList(),
            );
          },
        ),
    ],
  );
}
