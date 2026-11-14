import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_models.dart';

class EventFactsContent extends StatelessWidget {
  const EventFactsContent({
    super.key,
    required this.facts,
    required this.event,
    required this.time,
  });

  final List<Widget> facts;
  final EventDetail event;

  final String Function(DateTime) time;

  @override
  Widget build(BuildContext context) {
    final facts = this.facts;
    final event = this.event;
    final time = this.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Time, place, link and price as one grouped list.
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: AppRadius.xl,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < facts.length; i++) ...[
                  if (i > 0) Divider(height: 1, indent: 52, color: AppColors.border),
                  facts[i],
                ],
              ],
            ),
          ),
        ),
        if (event.description != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            event.description!,
            style: AppTypography.bodyLarge.copyWith(height: 25 / 16, color: AppColors.textStrong),
          ),
        ],
        const SizedBox(height: AppSpacing.s5),
        Text('Chương trình', style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.s2),
        if (event.schedule.isEmpty)
          Text('Chưa có chương trình chi tiết.', style: AppTypography.caption),
        for (final item in event.schedule)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 54,
                  child: Text(
                    time(item.startsAt),
                    style: AppTypography.bodySemiBold.copyWith(color: AppColors.link),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: AppTypography.bodyLarge),
                      Text(
                        '${when(item.startsAt)} – ${time(item.endsAt)}${item.description == null ? '' : '\n${item.description}'}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
