import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';

const _historyLabels = {
  'CREATED': 'Tạo lịch hẹn',
  'RESCHEDULED': 'Đổi thời gian',
  'CONFIRMED': 'Đã xác nhận',
  'CANCELLED': 'Đã hủy',
  'COMPLETED': 'Đã diễn ra',
  'DECLINED': 'Đối tác từ chối',
  'EXPIRED': 'Tự hủy do quá giờ chưa xác nhận',
};

/// The creator moves a proposed or confirmed meeting; it returns to "proposed" so every side
/// confirms the new time again (as on BizConnect Web).
class MeetingReschedule extends StatefulWidget {
  const MeetingReschedule({super.key, required this.meeting, required this.busy});
  final Meeting meeting;
  final bool busy;

  @override
  State<MeetingReschedule> createState() => _MeetingRescheduleState();
}

class _MeetingRescheduleState extends State<MeetingReschedule> {
  late DateTime? _start = widget.meeting.startsAt;
  late DateTime? _end = widget.meeting.endsAt;
  String? _error;

  Future<DateTime?> _pick(DateTime? current) async {
    final now = vietnamWallTime(DateTime.now());
    final wall = current == null ? null : vietnamWallTime(current);
    final initial = wall != null && wall.isAfter(now) ? wall : now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: initial,
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return vietnamInstant(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _submit() async {
    final start = _start;
    final end = _end;
    if (start == null || end == null || !start.isBefore(end) || !start.isAfter(DateTime.now())) {
      setState(
        () => _error = 'Thời gian không hợp lệ: bắt đầu ở tương lai và trước thời điểm kết thúc.',
      );
      return;
    }
    setState(() => _error = null);
    await context.read<MeetingCubit>().reschedule(start, end);
  }

  Widget _slot(String label, DateTime? value, ValueChanged<DateTime> onPicked) =>
      OutlinedButton.icon(
        onPressed: widget.busy
            ? null
            : () async {
                final picked = await _pick(value);
                if (picked != null) setState(() => onPicked(picked));
              },
        icon: const Icon(Icons.event_outlined, size: 18),
        label: Text(value == null ? label : '$label: ${when(value)}'),
      );

  @override
  Widget build(BuildContext context) => RecordCard(
    title: 'Đổi thời gian',
    subtitle: 'Đổi thời gian sẽ đưa lịch hẹn về trạng thái đề xuất để các bên xác nhận lại.',
    children: [
      _slot('Bắt đầu', _start, (value) {
        _start = value;
        final end = _end;
        if (end == null || !end.isAfter(value)) _end = value.add(const Duration(hours: 1));
      }),
      _slot('Kết thúc', _end, (value) => _end = value),
      if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
      FilledButton(onPressed: widget.busy ? null : _submit, child: const Text('Đổi thời gian')),
    ],
  );
}

/// What happened to the meeting, newest first.
class MeetingHistory extends StatefulWidget {
  const MeetingHistory({super.key, required this.companyId, required this.meetingId});
  final String companyId;
  final String meetingId;

  @override
  State<MeetingHistory> createState() => _MeetingHistoryState();
}

class _MeetingHistoryState extends State<MeetingHistory> {
  late Future<List<Json>> _history = context.read<NetworkingRepository>().meetingHistory(
    widget.companyId,
    widget.meetingId,
  );

  @override
  Widget build(BuildContext context) => RecordCard(
    title: 'Lịch sử',
    children: [
      FutureBuilder<List<Json>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return InlineAlert(
              tone: AlertTone.danger,
              message: 'Không tải được lịch sử lịch hẹn.',
              action: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(
                    () => _history = context.read<NetworkingRepository>().meetingHistory(
                      widget.companyId,
                      widget.meetingId,
                    ),
                  ),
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
                              _historyLabels[textOf(entry, 'eventType')] ??
                                  textOf(entry, 'eventType'),
                              style: AppTypography.bodySemiBold,
                            ),
                            Text(
                              when(DateTime.tryParse(textOf(entry, 'occurredAt'))),
                              style: AppTypography.caption,
                            ),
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
