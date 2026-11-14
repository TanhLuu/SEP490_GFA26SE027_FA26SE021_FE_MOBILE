import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../pages/discovery_pages_helpers.dart';

/// A newly posted need as a plain row: title, then kind, category and closing date.
class DiscoveryLatestRow extends StatelessWidget {
  const DiscoveryLatestRow({
    super.key,
    required this.need,
    required this.last,
    required this.onTap,
    this.own = false,
    this.withDescription = false,
  });
  final BusinessNeed need;
  final bool last;
  final VoidCallback onTap;

  /// The company's own post (shown in the full list, marked).
  final bool own;
  final bool withDescription;

  @override
  Widget build(BuildContext context) {
    final expires = need.expiresAt;
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                need.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 17,
                  height: 23 / 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (withDescription && need.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  need.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              ],
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    if (own)
                      TextSpan(
                        text: 'Bài của bạn · ',
                        style: TextStyle(color: AppColors.link, fontWeight: FontWeight.w600),
                      ),
                    TextSpan(
                      text: needTypeLabels[need.needType] ?? need.needType,
                      style: TextStyle(
                        color: discoveryKindColor(need.needType),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (need.productCategory != null)
                      TextSpan(text: ' · ${need.productCategory!.label}'),
                    if (expires != null)
                      TextSpan(text: ' · hạn ${expires.day}/${expires.month}/${expires.year}'),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
