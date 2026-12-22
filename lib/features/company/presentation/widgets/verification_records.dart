import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/segmented_choice.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/status_tone.dart';
import '../../domain/company_profile_change.dart';
import '../../domain/verification_case_view.dart';
import '../bloc/verification_bloc.dart' show caseKind, caseStatus;
import '../pages/verification_page_helpers.dart';

/// Closed requests and the profile change log behind one segmented control, so the page stays short:
/// requests show their status as a badge, changes are grouped by day and show only the time.
class VerificationRecords extends StatefulWidget {
  const VerificationRecords({super.key, required this.closed, required this.changes});
  final List<VerificationCaseView> closed;
  final List<CompanyProfileChange> changes;

  @override
  State<VerificationRecords> createState() => _VerificationRecordsState();
}

class _VerificationRecordsState extends State<VerificationRecords> {
  static const _preview = 6;
  bool _showChanges = false;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final total = _showChanges ? widget.changes.length : widget.closed.length;
    final visible = _expanded ? total : total.clamp(0, _preview);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedChoice<bool>(
          options: [
            (false, 'Yêu cầu (${widget.closed.length})'),
            (true, 'Lịch sử thay đổi (${widget.changes.length})'),
          ],
          selected: _showChanges,
          onChanged: (value) => setState(() {
            _showChanges = value;
            _expanded = false;
          }),
        ),
        const SizedBox(height: 8),
        if (total == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              _showChanges ? 'Chưa có thay đổi nào được ghi nhận.' : 'Chưa có yêu cầu nào đã đóng.',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          )
        else if (_showChanges)
          ..._changeRows(widget.changes.take(visible).toList())
        else
          for (final (index, view) in widget.closed.take(visible).indexed)
            _RequestRow(view: view, last: index == visible - 1),
        if (total > _preview)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'Thu gọn' : 'Xem thêm ${total - _preview} mục'),
            ),
          ),
      ],
    );
  }

  /// A day heading starts each run of changes made on the same day.
  List<Widget> _changeRows(List<CompanyProfileChange> changes) {
    final rows = <Widget>[];
    String? day;
    for (final (index, change) in changes.indexed) {
      final at = DateTime.tryParse(change.changedAt);
      final label = at == null ? '' : verificationDay(at);
      if (label != day) {
        day = label;
        rows.add(
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 8 : 18, bottom: 2),
            child: Text(label, style: AppTypography.eyebrow.copyWith(color: AppColors.textMuted)),
          ),
        );
      }
      final next = index + 1 < changes.length
          ? DateTime.tryParse(changes[index + 1].changedAt)
          : null;
      final lastOfDay = next == null || verificationDay(next) != label;
      rows.add(_ChangeRow(change: change, time: formatClock(at), last: lastOfDay));
    }
    return rows;
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.view, required this.last});
  final VerificationCaseView view;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final status = caseStatus(view);
    final reason = view.record.decisionReason;
    return _Divided(
      last: last,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  verificationKindLabels[caseKind(view)] ?? '',
                  style: AppTypography.bodySemiBold,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: verificationStatusLabel(view),
                tone: verificationStatusTones[status] ?? StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            verificationDeadline(view) ?? verificationDate(view.record.updatedAt),
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reason,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change, required this.time, required this.last});
  final CompanyProfileChange change;
  final String time;
  final bool last;

  @override
  Widget build(BuildContext context) => _Divided(
    last: last,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                verificationHistoryLabels[change.field] ?? change.field,
                style: AppTypography.bodySemiBold,
              ),
              const SizedBox(height: 2),
              Text(
                verificationHistoryDetail(change),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(time, style: AppTypography.caption.copyWith(color: AppColors.textMuted)),
      ],
    ),
  );
}

class _Divided extends StatelessWidget {
  const _Divided({required this.child, required this.last});
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: child),
  );
}
