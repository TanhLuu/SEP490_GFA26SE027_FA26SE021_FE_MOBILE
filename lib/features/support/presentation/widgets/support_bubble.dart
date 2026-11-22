import '../../../../core/widgets/d/chat_bubble_frame.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

/// A reply in the conversation: the business on the right in green, the support side on the left
/// on the quiet fill with its name; the time under the text.
class SupportBubble extends StatelessWidget {
  const SupportBubble({
    super.key,
    required this.mine,
    required this.time,
    required this.children,
    this.author,
  });
  final bool mine;
  final String? author;
  final String time;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final foreground = mine ? AppColors.onPrimary : AppColors.textPrimary;
    return ChatBubbleFrame(
      mine: mine,
      color: mine ? AppColors.primary : AppColors.subtle,
      child: DefaultTextStyle.merge(
        style: AppTypography.bodyLarge.copyWith(color: foreground),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          spacing: 4,
          children: [
            if (author != null)
              Text(
                author!,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ...children,
            if (time.isNotEmpty)
              Text(
                time,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  color: foreground.withValues(alpha: .75),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
