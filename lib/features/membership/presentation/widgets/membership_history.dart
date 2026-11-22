import '../../../../core/bloc/load_bloc.dart';
import '../bloc/membership_history_bloc.dart';
import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/d_list.dart';
import '../../domain/membership_repository.dart';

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
  late final _bloc = MembershipHistoryBloc(
    context.read<MembershipRepository>(),
    widget.companyId,
    widget.membershipId,
  );
  void _load() => _bloc.add(LoadRequested());

  @override
  void initState() {
    super.initState();
    if (widget.suspended) _load();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.xl,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
        leading: Icon(Icons.history_rounded, size: 20, color: AppColors.textSecondary),
        title: Text(
          widget.suspended ? 'Lý do tạm ngưng và lịch sử' : 'Lịch sử tham gia hiệp hội',
          style: AppTypography.bodySemiBold,
        ),
        initiallyExpanded: widget.suspended,
        onExpansionChanged: (open) {
          if (open && !_bloc.requested) _load();
        },
        children: [
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 4),
          BlocBuilder<MembershipHistoryBloc, LoadState<List<MembershipHistoryEntry>>>(
            bloc: _bloc,
            builder: (context, snapshot) {
              if (!_bloc.requested) return const SizedBox.shrink();
              if (snapshot.loading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(),
                );
              }
              if (snapshot.failure != null) {
                return TextButton(
                  onPressed: _load,
                  child: const Text('Chưa tải được lịch sử. Thử lại'),
                );
              }
              final items = [...?snapshot.data]
                ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Chưa có lịch sử.', style: AppTypography.bodyMedium),
                  ),
                );
              }
              return Column(
                children: items.indexed.map((entry) {
                  final (index, item) = entry;
                  final instant = DateTime.tryParse(item.occurredAt);
                  final at = instant == null ? null : vietnamWallTime(instant);
                  final date = at == null
                      ? 'Chưa có thời điểm'
                      : '${at.day}/${at.month}/${at.year} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
                  final event = item.eventType;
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
                  final reason = item.reason;
                  return DListRow(
                    title: title,
                    subtitle:
                        '$date${['SUSPENDED', 'TERMINATED'].contains(event) && reason.isNotEmpty ? ' · Lý do: $reason' : ''}',
                    last: index == items.length - 1,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    ),
  );
}
