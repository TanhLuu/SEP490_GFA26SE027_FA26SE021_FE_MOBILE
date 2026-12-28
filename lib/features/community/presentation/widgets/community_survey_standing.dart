import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

import 'community_widgets.dart';

/// Where the survey stands for the company: answered (and when), anonymous, or cancelled.
class CommunitySurveyStanding extends StatelessWidget {
  const CommunitySurveyStanding({super.key, required this.survey, required this.submitted});
  final SurveyParticipation survey;
  final bool submitted;

  @override
  Widget build(BuildContext context) {
    final cancelled = survey.cancelled;
    // Closed or not open yet, and not answered: MSG46, nothing to fill in.
    final closed = !cancelled && !submitted && survey.notAccepting;
    final title = cancelled
        ? 'Khảo sát đã bị hủy'
        : closed
        ? (survey.status == 'SCHEDULED' ? 'Khảo sát chưa mở' : 'Khảo sát đã đóng')
        : 'Doanh nghiệp đã trả lời khảo sát này';
    final detail = [
      if (closed && survey.status == 'SCHEDULED') 'Khảo sát chưa đến thời gian nhận câu trả lời.',
      if (closed && survey.status == 'CLOSED') 'Khảo sát không còn nhận phản hồi vì đã đóng.',
      if (cancelled && submitted)
        'Doanh nghiệp đã trả lời trước khi khảo sát bị hủy. Nội dung khảo sát và câu trả lời không còn được hiển thị.',
      if (cancelled && !submitted) 'Khảo sát không còn nhận phản hồi vì đã bị hủy.',
      if (cancelled && survey.cancellationReason != null) 'Lý do: ${survey.cancellationReason}',
      if (submitted && !cancelled && !survey.anonymousResponse && survey.submittedAt != null)
        'Đã gửi lúc ${when(survey.submittedAt)}.',
      if (submitted && !cancelled && survey.anonymousResponse)
        'Khảo sát ẩn danh: câu trả lời không được lưu kèm tài khoản hay doanh nghiệp, nên không thể mở lại để xem.',
      if (submitted && !cancelled && !survey.anonymousResponse && survey.myAnswers.isEmpty)
        'Không tìm thấy nội dung đã gửi của doanh nghiệp.',
    ].join(' ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cancelled ? AppColors.dangerSurface : AppColors.card,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              cancelled
                  ? Icons.cancel_rounded
                  : closed
                  ? Icons.lock_clock_outlined
                  : Icons.check_circle_rounded,
              size: 22,
              color: cancelled
                  ? AppColors.dangerAction
                  : closed
                  ? AppColors.textSecondary
                  : AppColors.success,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodySemiBold),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(detail, style: AppTypography.bodyMedium),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
