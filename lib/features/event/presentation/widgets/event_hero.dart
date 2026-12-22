import '../../../../app/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart';

import '../../domain/event_models.dart';

class EventHero extends StatelessWidget {
  const EventHero({
    super.key,
    required this.event,
    required this.associationName,
    required this.tenantId,
  });
  final EventDetail? event;
  final String associationName;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final event = this.event;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AssociationColoredBox(
        tenantId: tenantId,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Quay lại',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event == null ? 'Sự kiện' : when(event.startsAt),
                        style: AppTypography.bodySemiBold.copyWith(
                          fontSize: 14,
                          color: AppColors.onBrandMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        header: true,
                        child: Text(
                          event?.title ?? 'Chi tiết sự kiện',
                          style: AppTypography.brandTitle.copyWith(
                            fontSize: 28,
                            height: 33 / 28,
                            letterSpacing: -.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        [
                          'Tổ chức bởi $associationName',
                          if (event != null)
                            event.readOnly &&
                                    !const {'COMPLETED', 'CANCELLED'}.contains(event.status)
                                ? 'Hiệp hội ngừng hoạt động'
                                : event.phaseAt(DateTime.now()).label,
                        ].join(' · '),
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 14,
                          color: AppColors.onBrandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
