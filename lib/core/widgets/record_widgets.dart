import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../error/app_failure.dart';
import '../error/failure_messages.dart';
import '../network/json_readers.dart';
import 'inline_alert.dart';

class RecordError extends StatelessWidget {
  const RecordError({super.key, required this.failure, required this.reload, this.message});
  final AppFailure failure;
  final VoidCallback reload;
  final String? message;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineAlert(tone: AlertTone.danger, message: message ?? failureMessage(failure)),
      TextButton(onPressed: reload, child: const Text('Tải lại dữ liệu')),
    ],
  );
}

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    this.subtitle,
    this.status,
    this.children = const [],
  });
  final String title;
  final String? subtitle;
  final String? status;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.titleSmall),
          if (status != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(statusLabel(status!))),
            ),
          if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!),
          ...children,
        ],
      ),
    ),
  );
}

class RecordFacts extends StatelessWidget {
  const RecordFacts({super.key, required this.row, required this.fields});
  final Json row;
  final Map<String, String> fields;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in fields.entries)
        if (row[entry.key] != null && textOf(row, entry.key).isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
            child: Text('${entry.value}: ${textOf(row, entry.key)}'),
          ),
    ],
  );
}

String statusLabel(String value) =>
    const {
      'DRAFT': 'Bản nháp',
      'SUBMITTED': 'Đã gửi',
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
      'DECLINED': 'Đã từ chối',
      'ARCHIVED': 'Đã lưu trữ',
      'OPEN': 'Cần phản hồi',
      'RESPONDED': 'Đã phản hồi',
      'CLOSED': 'Đã đóng',
      'CREATED': 'Đã tạo',
      'SUCCEEDED': 'Thành công',
      'FAILED': 'Không thành công',
      'PAID': 'Đã thanh toán',
      'PARTIALLY_PAID': 'Thanh toán một phần',
      'ISSUED': 'Đã phát hành',
      'OVERDUE': 'Quá hạn',
      'REFUNDED': 'Đã hoàn tiền',
      'VOID': 'Vô hiệu',
      'INACTIVE': 'Không hoạt động',
      'REQUESTED': 'Đã yêu cầu',
      'PROCESSING': 'Đang xử lý',
    }[value] ??
    value;
