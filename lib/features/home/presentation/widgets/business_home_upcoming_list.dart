import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../pages/business_home_page_helpers.dart';
import 'business_home_upcoming_list_panel.dart';

class BusinessHomeUpcomingList extends StatelessWidget {
  const BusinessHomeUpcomingList({super.key, required this.items, required this.loading});
  final List<BusinessHomeUpcomingItem> items;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().subtract(const Duration(days: 1));
    final sorted = [
      ...items.where((i) => i.date != null && i.date!.isAfter(now)).toList()
        ..sort((a, b) => a.date!.compareTo(b.date!)),
      ...items.where((i) => i.date == null),
    ].take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Semantics(
            header: true,
            child: Text(
              'Sắp tới',
              style: AppTypography.titleLarge.copyWith(
                fontSize: 22,
                height: 28 / 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -.3,
              ),
            ),
          ),
        ),
        if (loading && sorted.isEmpty) const LinearProgressIndicator(),
        if (!loading && sorted.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Chưa có sự kiện, biểu quyết hay kỳ hạn nào sắp tới.',
              style: AppTypography.bodyMedium,
            ),
          ),
        for (final (index, item) in sorted.indexed)
          InkWell(
            onTap: () => context.push(item.path),
            child: BusinessHomeUpcomingListPanel(index: index, sorted: sorted, item: item),
          ),
      ],
    );
  }
}
