import 'status_palette.dart';
export 'status_palette.dart' show statusToneOf;
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../error/app_failure.dart';
import '../error/failure_messages.dart';
import '../network/json_readers.dart';
import '../utils/date_format.dart';
import 'app_ui.dart';
import 'inline_alert.dart';

export 'app_ui.dart';

class RecordError extends StatelessWidget {
  const RecordError({
    super.key,
    required this.failure,
    required this.reload,
    this.message,
    this.title = 'Không tải được dữ liệu',
  });
  final String title;
  final AppFailure failure;
  final VoidCallback reload;
  final String? message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: InlineAlert(
      tone: AlertTone.danger,
      title: title,
      message: message ?? failureMessage(failure),
      action: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(onPressed: reload, child: const Text('Tải lại dữ liệu')),
      ),
    ),
  );
}

/// A record (design D): its name as a section heading with the status as a colored word, an
/// optional line under it, then the facts and actions given as [children] on a quiet fill.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    this.subtitle,
    this.status,
    this.children = const [],
    this.onTap,
    this.statusTone,
  });
  final String title;
  final String? subtitle;

  /// Tone for an already translated [status]; codes get theirs from [statusToneOf].
  final StatusTone? statusTone;

  /// A status code (e.g. `ACTIVE`) or an already translated label.
  final String? status;
  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasStatus = status != null && status!.isNotEmpty;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 10, bottom: children.isEmpty ? 14 : 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: AppTypography.sectionTitle)),
              if (hasStatus || hasSubtitle) ...[
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    children: [
                      if (hasStatus)
                        TextSpan(
                          text: statusLabel(status!),
                          style: TextStyle(
                            color: statusTextColor(statusTone ?? statusToneOf(status!)),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (hasStatus && hasSubtitle) const TextSpan(text: ' · '),
                      if (hasSubtitle) TextSpan(text: subtitle),
                    ],
                  ),
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              ],
            ],
          ),
        ),
        if (children.isNotEmpty) AppPanel(onTap: onTap, children: children),
      ],
    );
  }
}

/// Label/value list like the Web `DetailList`: muted label above a semibold value, hairlines
/// between rows. Empty values are skipped.
class RecordFacts extends StatelessWidget {
  const RecordFacts({super.key, required this.row, required this.fields});
  final Json row;
  final Map<String, String> fields;
  @override
  Widget build(BuildContext context) {
    final entries = [
      for (final entry in fields.entries)
        if (row[entry.key] != null && textOf(row, entry.key).isNotEmpty) entry,
    ];
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) Divider(height: 1, color: AppColors.border),
          _Fact(label: entries[i].value, value: factValue(entries[i].key, row[entries[i].key])),
        ],
      ],
    );
  }
}

/// One label/value row: side by side for short values, stacked for long ones.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final valueStyle = AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500);
    final labelStyle = AppTypography.caption;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: labelStyle),
          const SizedBox(height: AppSpacing.s1),
          SelectableText(value, style: valueStyle),
        ],
      ),
    );
  }
}

/// How a record field reads: money as VND, status codes translated, dates in local format.
String factValue(String key, Object? value) {
  final money = key == 'amount' || key.endsWith('Amount');
  if (money && value is num) return formatMoney(value);
  if (money && value is String && num.tryParse(value) != null) return formatMoney(num.parse(value));
  final text = value is String ? value : '$value';
  if (key == 'status' || key.endsWith('Status') || key == 'transactionType') {
    return statusLabel(text);
  }
  return displayValue(text);
}

String statusLabel(String value) =>
    const {
      'DRAFT': 'Bản nháp',
      'SUBMITTED': 'Đã gửi',
      'UNDER_REVIEW': 'Đang xem xét',
      'AWAITING_OWNER': 'Chờ doanh nghiệp bổ sung',
      'NEED_MORE_INFO': 'Cần bổ sung',
      'APPROVED': 'Đã duyệt',
      'REJECTED': 'Từ chối',
      'WITHDRAWN': 'Đã rút',
      'PENDING_FEE': 'Chờ phí hội viên',
      'ACTIVE': 'Hoạt động',
      'SUSPENDED': 'Tạm ngưng',
      'EXPIRED': 'Hết hạn',
      'CANCELLED': 'Đã hủy',
      'PENDING': 'Đang chờ',
      'ACCEPTED': 'Đã chấp nhận',
      'CONNECTED': 'Đã kết nối',
      'BLOCKED': 'Đã chặn',
      'DECLINED': 'Đã từ chối',
      'ARCHIVED': 'Đã lưu trữ',
      'OPEN': 'Cần phản hồi',
      'RESPONDED': 'Đã phản hồi',
      'CLOSED': 'Đã đóng',
      'CREATED': 'Đã tạo',
      'SUCCEEDED': 'Thành công',
      'FAILED': 'Không thành công',
      'PAID': 'Đã thanh toán',
      'ISSUED': 'Chờ thanh toán',
      'VOID': 'Đã hủy',
      'INACTIVE': 'Không hoạt động',
      'REQUESTED': 'Đã yêu cầu',
      'PROCESSING': 'Đang xử lý',
      'PARTIALLY_PAID': 'Đã trả một phần',
      'PAYMENT': 'Thanh toán',
    }[value] ??
    value;
