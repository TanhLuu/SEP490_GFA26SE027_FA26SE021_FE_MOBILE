import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import 'meeting_overlap.dart';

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
    if (start == widget.meeting.startsAt && end == widget.meeting.endsAt) {
      setState(() => _error = meetingTimeUnchangedMessage);
      return;
    }
    if (!await confirmMeetingOverlap(context, start, end, excluding: widget.meeting.meetingId) ||
        !mounted) {
      return;
    }
    if (context.read<MeetingBloc>().state.meeting?.version != widget.meeting.version) return;
    setState(() => _error = null);
    await context.read<MeetingBloc>().ask(MeetingRescheduleRequested(start, end));
  }

  DFact _slot(String label, IconData icon, DateTime? value, ValueChanged<DateTime> onPicked) => (
    icon: icon,
    label: label,
    value: value == null ? 'Chọn thời gian' : when(value),
    onTap: widget.busy
        ? null
        : () async {
            final picked = await _pick(value);
            if (mounted && picked != null) setState(() => onPicked(picked));
          },
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DHeading('Đổi thời gian'),
      Text(
        'Cả hai bên đều có thể đổi thời gian. Bên đổi đồng ý với giờ mới; bên còn lại cần xác nhận lại.',
        style: AppTypography.bodyMedium.copyWith(fontSize: 14),
      ),
      const SizedBox(height: 12),
      DFactGroup([
        _slot('Bắt đầu', Icons.play_circle_outline_rounded, _start, (value) {
          _start = value;
          final end = _end;
          if (end == null || !end.isAfter(value)) _end = value.add(const Duration(hours: 1));
        }),
        _slot('Kết thúc', Icons.stop_circle_outlined, _end, (value) => _end = value),
      ]),
      if (_error != null) ...[
        const SizedBox(height: 10),
        InlineAlert(tone: AlertTone.danger, message: _error!),
      ],
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: widget.busy ? null : _submit,
        child: const Text('Đổi sang thời gian này'),
      ),
    ],
  );
}

/// What happened to the meeting, newest first.
