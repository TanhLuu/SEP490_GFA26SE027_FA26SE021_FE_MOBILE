import '../../../../core/bloc/load_bloc.dart';
import '../bloc/meeting_history_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../networking_identity.dart';

/// "Bạn" when the reader made the change, "Đối tác" otherwise. Saying no to a proposal is recorded as DECLINED.
String meetingHistoryLabel(MeetingHistoryEntry entry, String? reader) {
  final mine = reader != null && entry.changedByAccountId?.toLowerCase() == reader.toLowerCase();
  if (entry.eventType == 'CANCELLED' && entry.details == 'Meeting cancelled automatically') {
    return 'Lịch hẹn tự hủy khi kết nối kết thúc';
  }
  final who = mine ? 'Bạn' : 'Đối tác';
  if (entry.eventType == 'RESCHEDULED') {
    final parts = entry.details
        ?.replaceFirst('Schedule changed from ', '')
        .split(RegExp(' to |/'))
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .toList();
    if (parts != null && parts.length == 4) {
      return '$who đã đổi thời gian\nTừ ${formatPeriod(parts[0], parts[1])}\nSang ${formatPeriod(parts[2], parts[3])}';
    }
  }
  return switch (entry.eventType) {
    'CREATED' => '$who đã tạo lịch hẹn',
    'RESCHEDULED' => '$who đã đổi thời gian',
    'CONFIRMED' => '$who đã đồng ý, lịch hẹn được xác nhận',
    'CANCELLED' => '$who đã hủy lịch hẹn',
    'DECLINED' => '$who đã từ chối lịch hẹn',
    'COMPLETED' => '$who đã đánh dấu đã diễn ra',
    'EXPIRED' => 'Tự hủy do quá giờ chưa xác nhận',
    _ => entry.eventType,
  };
}

/// Either participant can propose a new time; the other side confirms again.
class MeetingHistory extends StatefulWidget {
  const MeetingHistory({super.key, required this.companyId, required this.meetingId});
  final String companyId;
  final String meetingId;

  @override
  State<MeetingHistory> createState() => _MeetingHistoryState();
}

class _MeetingHistoryState extends State<MeetingHistory> {
  late final _bloc = MeetingHistoryBloc(
    context.read<NetworkingRepository>(),
    widget.companyId,
    widget.meetingId,
  )..add(LoadRequested());

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DHeading('Lịch sử'),
      BlocBuilder<MeetingHistoryBloc, LoadState<List<MeetingHistoryEntry>>>(
        bloc: _bloc,
        builder: (context, snapshot) {
          if (snapshot.loading) {
            return const LinearProgressIndicator();
          }
          if (snapshot.failure != null) {
            return InlineAlert(
              tone: AlertTone.danger,
              message: 'Không tải được lịch sử lịch hẹn.',
              action: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _bloc.add(LoadRequested()),
                  child: const Text('Thử lại'),
                ),
              ),
            );
          }
          final entries = snapshot.data ?? const [];
          if (entries.isEmpty) {
            return Text('Chưa có lịch sử.', style: AppTypography.bodyMedium);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6, right: 10),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meetingHistoryLabel(entry, ownAccountId(context)),
                              style: AppTypography.bodySemiBold,
                            ),
                            Text(when(entry.occurredAt), style: AppTypography.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}
