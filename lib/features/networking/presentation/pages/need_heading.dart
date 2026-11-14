import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import 'discovery_pages_helpers.dart';

class NeedHeading extends StatelessWidget {
  const NeedHeading({super.key, required this.need});
  final BusinessNeed need;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Design D: kind, title, who posted it, what they need, then the next step.
        Text(
          (needTypeLabels[need.needType] ?? need.needType).toUpperCase(),
          style: AppTypography.eyebrow.copyWith(
            fontWeight: FontWeight.w700,
            color: discoveryKindColor(need.needType),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          need.title,
          style: AppTypography.brandTitle.copyWith(
            fontSize: 26,
            height: 32 / 26,
            letterSpacing: -.6,
          ),
        ),
        if (need.productCategory != null || need.expiresAt != null) ...[
          const SizedBox(height: 6),
          Text(
            [
              if (need.productCategory != null) need.productCategory!.label,
              if (need.expiresAt != null) 'hiển thị đến ${when(need.expiresAt)}',
            ].join(' · '),
            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
          ),
        ],
      ],
    );
  }
}
