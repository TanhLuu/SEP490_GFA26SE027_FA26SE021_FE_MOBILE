import '../../core/widgets/app_ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/community/presentation/community_routes.dart';

import '../../features/community/presentation/bloc/community_blocs.dart';
import '../../features/community/presentation/widgets/business_association_bar.dart';

import '../../features/community/domain/community_models.dart' show CommunityAssociation;
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/membership/presentation/pages/association_info_page.dart';
import '../../features/membership/presentation/widgets/association_tint.dart';
import '../../features/membership/presentation/widgets/open_member_detail.dart';

import '../theme/app_colors.dart';

import '../theme/app_typography.dart';
import 'business_shell_helpers.dart';
import 'association_header_name.dart';

class BusinessShellAssociationHeader extends StatelessWidget {
  const BusinessShellAssociationHeader({
    super.key,
    required this.location,
    required this.association,
    required this.segments,
  });
  final String location;
  final CommunityAssociation association;
  final double segments;

  static TextStyle get nameStyle => AppTypography.brandTitle.copyWith(
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -.3,
    color: Colors.white,
  );
  static TextStyle get statusStyle =>
      AppTypography.bodyMedium.copyWith(fontSize: 15, color: AppColors.onBrandMuted);

  @override
  Widget build(BuildContext context) {
    final several = context.select((CommunityScopeBloc bloc) => bloc.state.associations.length > 1);
    final selected = businessShellBulletinPages.contains(location) ? communityPath : location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: AssociationColoredBox(
            tenantId: association.tenantId,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AssociationHeaderToolbar(association: association),
                    const SizedBox(height: 16),
                    AssociationHeaderName(
                      several: several,
                      location: location,
                      association: association,
                      nameStyle: nameStyle,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        'Hội viên · ${associationStatusLabel(association.membershipStatus)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: statusStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ColoredBox(
          color: AppColors.scaffold,
          child: SizedBox(
            height: segments,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              child: SegmentedChoice<String>(
                options: [for (final item in businessNavigation[3].items) (item.path, item.label)],
                selected: selected,
                onChanged: context.go,
                oneLine: true,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AssociationHeaderToolbar extends StatelessWidget {
  const _AssociationHeaderToolbar({required this.association});

  final CommunityAssociation association;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Các hiệp hội của tôi',
            onPressed: () => context.go(membershipsPath),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 4),
          AssociationMark(
            tenantId: association.tenantId,
            name: association.name,
            size: 36,
            onColor: true,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              // Shrinks a little on a narrow phone with large text instead of being cut off.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Thông tin hiệp hội',
                      onPressed: () => showAssociationInfo(
                        context,
                        tenantId: association.tenantId,
                        name: association.name,
                      ),
                      icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 4),
                    Material(
                      color: AppColors.onBrandFill,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => openMembershipOf(context, association.tenantId),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: Text(
                            'Gói & hội phí',
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
