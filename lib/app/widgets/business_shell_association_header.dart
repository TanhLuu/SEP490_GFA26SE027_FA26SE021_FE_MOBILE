import '../../features/membership/presentation/bloc/membership_navigation_cubit.dart';
import '../../core/widgets/app_ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/access_context.dart';
import '../../features/community/presentation/community_routes.dart';

import '../../features/community/presentation/bloc/community_cubits.dart';
import '../../features/community/presentation/widgets/business_association_bar.dart';

import '../../features/community/domain/community_models.dart' show CommunityAssociation;
import '../../features/membership/domain/membership_repository.dart';
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/membership/presentation/pages/association_info_page.dart';
import '../../features/membership/presentation/widgets/association_tint.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../theme/app_colors.dart';

import '../theme/app_typography.dart';
import 'business_shell_helpers.dart';
import 'business_shell_association_header_section.dart';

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
    fontSize: 30,
    height: 35 / 30,
    letterSpacing: -.6,
    color: Colors.white,
  );
  static TextStyle get statusStyle =>
      AppTypography.bodyMedium.copyWith(fontSize: 15, color: const Color(0xC7FFFFFF));

  /// The membership of this association, for its packages and fees; the list when not found.
  Future<void> _openFees(BuildContext context) async {
    final access = context.read<AuthBloc>().state.access;
    final companyId = access is ResolvedAccess ? access.scopeId ?? '' : '';
    final lookup = MembershipNavigationCubit(context.read<MembershipRepository>(), companyId);
    final membershipId = await lookup.find(association.tenantId);
    await lookup.close();
    if (!context.mounted) return;
    if (membershipId == null) {
      context.go(membershipsPath);
    } else {
      context.push('/memberships/detail/$membershipId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final several = context.select(
      (CommunityScopeCubit cubit) => cubit.state.associations.length > 1,
    );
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
                    _BusinessShellAssociationHeaderContent(
                      association: association,
                      openFees: _openFees,
                    ),
                    const SizedBox(height: 16),
                    BusinessShellAssociationHeaderSection(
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BusinessShellAssociationHeaderContent extends StatelessWidget {
  const _BusinessShellAssociationHeaderContent({required this.association, required this.openFees});

  final CommunityAssociation association;

  final Future<void> Function(BuildContext) openFees;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final association = this.association;
    final openFees = this.openFees;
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
          const Spacer(),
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
            color: const Color(0x29FFFFFF),
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => openFees(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  'Gói & hội phí',
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
