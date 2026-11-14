import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';

import '../../../app/theme/app_typography.dart';

import 'bloc/assistant_cubit.dart';

class AssistantMessageCardContent extends StatelessWidget {
  const AssistantMessageCardContent({super.key, required this.message});
  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('Nguồn & lưu ý', style: AppTypography.caption),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final citation in message.citations)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (citation.title != null && citation.title!.isNotEmpty)
                            Text(
                              citation.title!,
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          if (citation.excerpt.isNotEmpty)
                            Text(
                              citation.excerpt,
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (message.disclaimer.isNotEmpty)
              Text(message.disclaimer, style: AppTypography.caption),
          ],
        ),
      ],
    );
  }
}
