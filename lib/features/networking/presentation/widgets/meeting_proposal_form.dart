import 'package:bizconnect_mobile/features/membership/domain/membership_repository.dart';
import '../networking_identity.dart';
import 'meeting_overlap.dart';
import '../../../../core/utils/date_format.dart';

import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/app_ui.dart' show SegmentedChoice;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/unsaved_changes.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_blocs.dart';
import '../networking_paths.dart';

import '../pages/connection_pages_helpers.dart';

class MeetingProposalForm extends StatefulWidget {
  const MeetingProposalForm({super.key, required this.choices, this.preferred});
  final Map<String, String> choices;
  final String? preferred;

  @override
  State<MeetingProposalForm> createState() => _MeetingProposalFormState();
}

class _MeetingProposalFormState extends State<MeetingProposalForm> {
  final _title = TextEditingController();
  final _link = TextEditingController();
  final _address = TextEditingController();

  /// Each kind keeps its own text: a meeting link never becomes an address.
  TextEditingController get _place => _type == 'ONLINE' ? _link : _address;
  bool get _dirty =>
      _start != null || [_title, _link, _address].any((field) => field.text.trim().isNotEmpty);
  String _type = 'ONLINE';
  DateTime? _start;
  Duration _length = const Duration(hours: 1);
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final field in [_title, _link, _address]) {
      field.addListener(_typed);
    }
  }

  void _typed() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _address.dispose();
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
    if (time == null || !mounted) return;
    setState(
      () => _start = vietnamInstant(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  String? _selected;
  bool _checking = false;
  final _remaining = <String, Future<num?>>{};
  Future<num?> _quota(String id) async {
    final rows = await context.read<MembershipRepository>().membershipUsage(
      ownCompanyId(context),
      id,
    );
    return rows.where((x) => x.fieldName == 'meetingRequestsPerMonth').firstOrNull?.remaining;
  }

  Future<void> _submit(String tenant) async {
    final start = _start;
    final place = _place.text.trim();
    String? error;
    if (_title.text.trim().isEmpty) {
      error = 'Vui lòng nhập tiêu đề lịch hẹn.';
    } else if (start == null || !start.isAfter(DateTime.now())) {
      error = 'Chọn thời gian bắt đầu ở tương lai.';
    } else if (_type == 'ONLINE' && !RegExp(r'^https?://\S+$').hasMatch(place)) {
      error = 'Vui lòng nhập đường dẫn họp trực tuyến (http/https).';
    } else if (_type == 'OFFLINE' && place.isEmpty) {
      error = 'Vui lòng nhập địa điểm gặp.';
    }
    setState(() => _error = error);
    if (error != null) return;
    if (_checking) return;
    setState(() => _checking = true);
    final end = start!.add(_length);
    final input = (_type, _title.text, _selected);
    final proceed = await confirmMeetingOverlap(context, start, end);
    if (!mounted) return;
    setState(() => _checking = false);
    if (!proceed ||
        start != _start ||
        end != start.add(_length) ||
        place != _place.text.trim() ||
        input != (_type, _title.text, _selected) ||
        !widget.choices.containsKey(tenant)) {
      return;
    }
    context.read<MeetingProposalBloc>().add(
      MeetingProposalSubmitted(
        tenantId: tenant,
        title: _title.text.trim(),
        meetingType: _type,
        startsAt: start,
        endsAt: start.add(_length),
        meetingUrl: _type == 'ONLINE' ? place : null,
        locationText: _type == 'OFFLINE' ? place : null,
      ),
    );
  }

  void _created(BuildContext context, MeetingProposalState state) {
    final id = state.createdMeetingId;
    if (id != null) connectionOpenFromSheet(context, networkingMeetingPath(id));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<MeetingProposalBloc, MeetingProposalState>(
    listenWhen: (previous, current) => current.createdMeetingId != previous.createdMeetingId,
    listener: _created,
    builder: (context, state) {
      final choices = widget.choices;
      final tenant = choices.containsKey(_selected)
          ? _selected!
          : choices.containsKey(widget.preferred)
          ? widget.preferred!
          : choices.keys.first;
      return UnsavedChanges(
        dirty: _dirty && !state.submitting && state.createdMeetingId == null,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            const _MeetingParticipationNotice(),
            const SizedBox(height: 12),
            if (choices.length > 1)
              ParticipationViewFilter(
                label: 'Hiệp hội sử dụng lượt hẹn',
                value: tenant,
                options: choices,
                onChanged: (v) => setState(() => _selected = v),
              )
            else
              Text('Hiệp hội: ${choices[tenant]}'),
            FutureBuilder<num?>(
              key: ValueKey(tenant),
              future: _remaining.putIfAbsent(tenant, () => _quota(tenant)),
              builder: (_, snapshot) => Text(
                snapshot.data != null
                    ? 'Còn ${snapshot.data} lượt đặt lịch trong tháng'
                    : snapshot.hasError
                    ? 'Chưa tải được hạn mức đặt lịch.'
                    : '',
                style: AppTypography.caption,
              ),
            ),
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
              key: ValueKey(_type),
              controller: _place,
              maxLength: _type == 'ONLINE' ? 1000 : 2000,
              decoration: InputDecoration(
                labelText: _type == 'ONLINE' ? 'Đường dẫn họp' : 'Địa điểm',
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            _MeetingTimeFacts(start: _start, pickStart: _pickStart),
            const SizedBox(height: AppSpacing.s4),
            Text('Thời lượng', style: AppTypography.caption),
            const SizedBox(height: 6),
            ParticipationViewFilter(
              label: 'Thời lượng',
              value: '${_length.inMinutes}',
              options: const {'30': '30 phút', '60': '1 giờ', '120': '2 giờ'},
              onChanged: (value) => setState(() => _length = Duration(minutes: int.parse(value))),
            ),
            if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
            if (state.failure != null)
              InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
            const SizedBox(height: AppSpacing.s2),
            LoadingButton(
              label: 'Gửi đề xuất lịch hẹn',
              loading: state.submitting || _checking,
              onPressed: () => _submit(tenant),
            ),
          ],
        ),
      );
    },
  );
}

class _MeetingTimeFacts extends StatelessWidget {
  const _MeetingTimeFacts({required this.start, required this.pickStart});

  final DateTime? start;
  final Future<void> Function() pickStart;

  @override
  Widget build(BuildContext context) {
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
    return Text(
      'Lịch hẹn được xác nhận khi đại diện đối tác đồng ý.',
      style: AppTypography.caption,
    );
  }
}
