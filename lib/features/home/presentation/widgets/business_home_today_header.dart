import 'package:flutter/material.dart';

import '../../../../app/router/business_shell.dart' show HeaderFrame;

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/notification/notification_api.dart';

import '../pages/business_home_page_helpers.dart';

/// Today's date as an overline, the large "Hôm nay" title and notifications (design D); the
/// greeting sits on the hero card below.
class BusinessHomeTodayHeader extends StatelessWidget {
  const BusinessHomeTodayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${businessHomeWeekdays[now.weekday - 1]}, ${now.day} THÁNG ${now.month}',
                style: AppTypography.eyebrow,
              ),
              const SizedBox(height: 2),
              Semantics(
                header: true,
                child: Text('Hôm nay', style: AppTypography.brandTitle.copyWith(fontSize: 34)),
              ),
            ],
          ),
        ),
        const HeaderFrame(child: NotificationBellButton()),
      ],
    );
  }
}
