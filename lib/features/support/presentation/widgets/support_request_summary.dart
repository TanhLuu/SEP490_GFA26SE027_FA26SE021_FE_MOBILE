import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/support_models.dart';
import 'support_view_helpers.dart';

class SupportRequestSummary extends StatelessWidget {
  const SupportRequestSummary({super.key, required this.request});
  final SupportRequest request;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DDetailHeader(
        eyebrow: 'Gửi tới ${request.recipientLabel}',
        title: request.subject,
        status: request.statusLabel,
        statusColor: supportStatusColor(request.statusCode),
        detail: formatDateTime(DateTime.tryParse(request.createdAt)),
      ),
      if (request.description.isNotEmpty) ...[
        const SizedBox(height: 16),
        _SupportDescription(description: request.description),
      ],
      if (request.status == SupportStatus.resolved) ...[
        const SizedBox(height: 16),
        InlineAlert(
          tone: AlertTone.success,
          message: [
            if (request.resolutionText.isNotEmpty &&
                request.resolutionText != 'Yêu cầu đã được đánh dấu là đã giải quyết.')
              'Kết quả xử lý: ${request.resolutionText}',
            'Yêu cầu đã được giải quyết và kết thúc. Nếu có vấn đề khác, hãy gửi yêu cầu hỗ trợ mới.',
          ].join('\n'),
        ),
      ],
    ],
  );
}

class _SupportDescription extends StatelessWidget {
  const _SupportDescription({required this.description});
  final String description;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mô tả', style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(description, style: AppTypography.bodyLarge),
        ],
      ),
    ),
  );
}
