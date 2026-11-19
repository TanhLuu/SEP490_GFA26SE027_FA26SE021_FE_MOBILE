import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import '../widgets/discovery_partner_suggestion.dart';

TextStyle get discoveryH2 => AppTypography.titleLarge.copyWith(
  fontSize: 22,
  height: 28 / 22,
  fontWeight: FontWeight.w700,
  letterSpacing: -.3,
);

/// Color of a post's kind: buying in amber, selling in green, anything else in blue.
Color discoveryKindColor(String needType) => switch (needType) {
  'BUY' => AppColors.warningText,
  'SELL' => AppColors.success,
  _ => AppColors.link,
};

/// The AI's assessment of one suggested partner for one own post: score, related post, trade
/// terms and the AI's note, with the company and the post's other suggestions one tap away.
void discoveryShowPartnerAssessment(
  BuildContext context, {
  required String needId,
  required String needTitle,
  required RecommendedCompany item,
  required String tenantId,
  required DateTime? generatedAt,
  required bool refreshing,
  int suggestions = 0,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * .85),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Đánh giá mức phù hợp', style: AppTypography.titleMedium)),
              IconButton(
                tooltip: 'Đóng',
                onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          if (needTitle.isNotEmpty)
            Text(
              'Cho bài “$needTitle” của bạn',
              style: AppTypography.bodyMedium.copyWith(fontSize: 14),
            ),
          const SizedBox(height: 12),
          DiscoveryPartnerSuggestion(
            item: item,
            needId: needId,
            tenantId: tenantId,
            generatedAt: generatedAt,
            refreshing: refreshing,
          ),
          // From the home card (it holds only the top few): the post's whole list is one tap away.
          if (suggestions > 0)
            TextButton(
              onPressed: () {
                Navigator.pop(sheetContext);
                context.push(networkingNeedPath(needId));
              },
              child: const Text('Xem tất cả đối tác gợi ý cho bài này'),
            ),
        ],
      ),
    ),
  );
}

/// A connection that was withdrawn, declined or ended can be requested again (Backend retry rule).
bool reconnectable(String status) => const {'CANCELLED', 'DECLINED', 'CLOSED'}.contains(status);
