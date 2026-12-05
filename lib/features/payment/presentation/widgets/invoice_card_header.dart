import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/payment_repository.dart';

import '../../../../core/widgets/record_widgets.dart';

class InvoiceCardHeader extends StatelessWidget {
  const InvoiceCardHeader({
    super.key,
    required this.invoice,
    required this.status,
    required this.paid,
    required this.when,
    required this.number,
  });

  final InvoiceRecord invoice;
  final String status;
  final bool paid;
  final String when;
  final String number;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${invoice.sourceType == 'EVENT_FEE' ? 'Phí sự kiện' : 'Phí hội viên'} · ${invoice.tenantName}',
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 17,
                    height: 23 / 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: statusLabel(status),
                        style: TextStyle(
                          color: StatusBadge.colorOf(statusToneOf(status)),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' · ${paid ? 'thanh toán lúc' : 'phát hành lúc'} ${when.isEmpty ? 'chưa có thông tin' : when}',
                      ),
                    ],
                  ),
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  number.isEmpty ? 'Hóa đơn' : number,
                  style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.textMuted),
                ),
                if (invoice.refundedOn case final refundedOn?) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Hiệp hội đã hoàn phí ngoài BizConnect ngày ${refundDate(refundedOn)}',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: StatusBadge.colorOf(StatusTone.info),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                factValue('totalAmount', invoice.totalAmount),
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
            ],
          ),
        ],
      ),
    );
  }
}

/// `2026-11-26` → `26/11/2026`; anything else is shown as received.
String refundDate(String value) {
  final parts = value.split('-');
  return parts.length == 3 ? '${parts[2]}/${parts[1]}/${parts[0]}' : value;
}
