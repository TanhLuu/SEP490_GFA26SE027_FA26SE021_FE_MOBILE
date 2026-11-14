import '../../../../core/utils/date_format.dart';

import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/app_ui.dart' show ChoiceFrame, SegmentedChoice;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

import '../pages/connection_pages_helpers.dart';

class MeetingProposalForm extends StatefulWidget {
  const MeetingProposalForm({super.key});

  @override
  State<MeetingProposalForm> createState() => _MeetingProposalFormState();
}

class _MeetingProposalFormState extends State<MeetingProposalForm> {
  final _title = TextEditingController();
  final _place = TextEditingController();
  String _type = 'ONLINE';
  DateTime? _start;
  Duration _length = const Duration(hours: 1);
  Set<String>? _invited;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = vietnamWallTime(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _start == null ? now.add(const Duration(days: 1)) : vietnamWallTime(_start!),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(
      () => _start = vietnamInstant(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  void _submit(List<String> candidates) {
    final invited = (_invited ?? candidates.toSet()).toList();
    final start = _start;
    final place = _place.text.trim();
    String? error;
    if (_title.text.trim().isEmpty) {
      error = 'Nhập tiêu đề lịch hẹn.';
    } else if (start == null || !start.isAfter(DateTime.now())) {
      error = 'Chọn thời gian bắt đầu ở tương lai.';
    } else if (_type == 'ONLINE' && !RegExp(r'^https?://\S+$').hasMatch(place)) {
      error = 'Nhập đường dẫn họp trực tuyến (http/https).';
    } else if (_type == 'OFFLINE' && place.isEmpty) {
      error = 'Nhập địa điểm gặp.';
    } else if (invited.isEmpty) {
      error = 'Chọn ít nhất một người đại diện của đối tác.';
    }
    setState(() => _error = error);
    if (error != null) return;
    context.read<MeetingProposalCubit>().submit(
      tenantId: context.read<CommunityScopeCubit>().state.current?.tenantId,
      title: _title.text.trim(),
      meetingType: _type,
      startsAt: start!,
      endsAt: start.add(_length),
      invited: invited,
      meetingUrl: _type == 'ONLINE' ? place : null,
      locationText: _type == 'OFFLINE' ? place : null,
    );
  }

  void _created(BuildContext context, MeetingProposalState state) {
    final id = state.createdMeetingId;
    if (id != null) connectionOpenFromSheet(context, networkingMeetingPath(id));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<MeetingProposalCubit, MeetingProposalState>(
    listenWhen: (previous, current) => current.createdMeetingId != previous.createdMeetingId,
    listener: _created,
    builder: (context, state) {
      final invited = _invited ?? state.candidates.toSet();
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          const _MeetingParticipationNotice(),
          const SizedBox(height: AppSpacing.s4),
          TextField(
            controller: _title,
            maxLength: 250,
            decoration: const InputDecoration(labelText: 'Tiêu đề *'),
          ),
          const SizedBox(height: AppSpacing.s4),
          SegmentedChoice<String>(
            options: const [('ONLINE', 'Trực tuyến'), ('OFFLINE', 'Gặp trực tiếp')],
            selected: _type,
            onChanged: (value) => setState(() => _type = value),
          ),
          const SizedBox(height: AppSpacing.s4),
          TextField(
            controller: _place,
            decoration: InputDecoration(
              labelText: _type == 'ONLINE' ? 'Đường dẫn họp' : 'Địa điểm',
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          _MeetingProposalFormContent(start: _start, pickStart: _pickStart),
          const SizedBox(height: AppSpacing.s4),
          Text('Thời lượng', style: AppTypography.caption),
          const SizedBox(height: 6),
          ParticipationViewFilter(
            label: 'Thời lượng',
            value: '${_length.inMinutes}',
            options: const {'30': '30 phút', '60': '1 giờ', '120': '2 giờ'},
            onChanged: (value) => setState(() => _length = Duration(minutes: int.parse(value))),
          ),
          const DHeading('Mời đại diện đối tác', top: 8),
          if (!state.loading && state.candidates.isEmpty)
            const InlineAlert(
              tone: AlertTone.warning,
              message: 'Đối tác chưa có người đại diện đủ điều kiện. Hãy thử tải lại sau.',
            ),
          for (final accountId in state.candidates)
            ChoiceFrame(
              selected: invited.contains(accountId),
              child: CheckboxListTile(
                value: invited.contains(accountId),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  state.candidateNames[accountId.toLowerCase()] ?? 'Người đại diện chưa có tên',
                  style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Đã phản hồi kết nối hoặc nhắn tin với doanh nghiệp bạn'),
                onChanged: (checked) => setState(() {
                  final next = {...invited};
                  checked == true ? next.add(accountId) : next.remove(accountId);
                  _invited = next;
                }),
              ),
            ),
          if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
          if (state.failure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
          const SizedBox(height: AppSpacing.s2),
          LoadingButton(
            label: 'Gửi đề xuất lịch hẹn',
            loading: state.submitting,
            onPressed: state.candidates.isEmpty ? null : () => _submit(state.candidates),
          ),
        ],
      );
    },
  );
}

class _MeetingProposalFormContent extends StatelessWidget {
  const _MeetingProposalFormContent({required this.start, required this.pickStart});

  final DateTime? start;

  final Future<void> Function() pickStart;

  @override
  Widget build(BuildContext context) {
    final start = this.start;
    final pickStart = this.pickStart;
    return DFactGroup([
      (
        icon: Icons.schedule_rounded,
        label: 'Bắt đầu',
        value: start == null ? 'Chọn ngày và giờ' : when(start),
        onTap: pickStart,
      ),
    ]);
  }
}

class _MeetingParticipationNotice extends StatelessWidget {
  const _MeetingParticipationNotice();
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Text(
      'Bạn được tự động thêm vào lịch hẹn. Lịch hẹn được xác nhận khi đại diện cả hai doanh nghiệp đồng ý.',
      style: AppTypography.caption,
    );
  }
}
