import '../../domain/membership_record.dart';
import 'association_availability_notice.dart';
import 'association_tint.dart';

import '../membership_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../../../core/widgets/record_widgets.dart';

import 'membership_association_card_content.dart';
import 'membership_association_card_section.dart';

/// One membership as the association's colored card (design D). An active membership shows its
/// sections (Bản tin, Sự kiện, Biểu quyết, Khảo sát) as buttons on the card, so it is plain that
/// the card opens the association's space; any other shows the next step and opens the
/// membership. "Gói & hội phí" opens the membership with its packages, fees and actions.
class MembershipAssociationCard extends StatelessWidget {
  const MembershipAssociationCard({super.key, required this.row});
  final MembershipRecord row;

  static const _sections = [
    (label: 'Bản tin', icon: Icons.article_outlined, path: communityPath),
    (label: 'Sự kiện', icon: Icons.event_outlined, path: communityEventsPath),
    (label: 'Biểu quyết', icon: Icons.how_to_vote_outlined, path: communityVotingPath),
    (label: 'Khảo sát', icon: Icons.fact_check_outlined, path: communitySurveysPath),
  ];

  @override
  Widget build(BuildContext context) {
    final status = row.status;
    final name = row.tenantName;
    final tenantId = row.tenantId;
    final package = row.packageName;
    final detail = '/memberships/detail/${row.membershipId}';
    final ends = DateTime.tryParse((row.currentTermEndsAt ?? ''));
    final days = ends?.difference(DateTime.now()).inDays;
    final active = status == 'ACTIVE';
    final soon = active && days != null && days <= 30;
    final scope = context.read<CommunityScopeCubit>();
    final inSpace = active && scope.state.associations.any((a) => a.tenantId == tenantId);
    void openSpace(String path) {
      scope.select(tenantId);
      context.go(path);
    }

    const soft = Color(0xB3FFFFFF);
    final term = active && ends != null
        ? 'Hiệu lực đến ${factValue('currentTermEndsAt', row.currentTermEndsAt).split(' ').first}'
              '${days == null
                  ? ''
                  : soon
                  ? ' · còn ${days < 0 ? 0 : days} ngày'
                  : ' · còn $days ngày'}'
        : membershipStatusLabels[status] ?? status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AssociationMaterial(
            tenantId: tenantId,
            borderRadius: AppRadius.xxl,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MembershipAssociationCardContent(
                  inSpace: inSpace,
                  detail: detail,
                  package: package,
                  soft: soft,
                  tenantId: tenantId,
                  name: name,
                  term: term,
                  soon: soon,
                  openSpace: openSpace,
                ),
                const Divider(height: 1, color: Color(0x26FFFFFF)),
                if (inSpace)
                  // The association's space, one tap per section.
                  MembershipAssociationCardSection(
                    sections: _sections,
                    name: name,
                    openSpace: openSpace,
                  )
                else
                  InkWell(
                    onTap: () => context.push(detail),
                    splashColor: const Color(0x1FFFFFFF),
                    child: _MembershipAssociationCardSection(status: status),
                  ),
              ],
            ),
          ),
          AssociationAvailabilityNotice(
            tenantId: tenantId,
            padding: const EdgeInsets.only(top: AppSpacing.s2),
          ),
        ],
      ),
    );
  }
}

class _MembershipAssociationCardSection extends StatelessWidget {
  const _MembershipAssociationCardSection({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final status = this.status;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              membershipNextSteps[status] ?? 'Xem chi tiết hội viên',
              style: AppTypography.bodySemiBold.copyWith(fontSize: 14.5, color: Colors.white),
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
        ],
      ),
    );
  }
}
