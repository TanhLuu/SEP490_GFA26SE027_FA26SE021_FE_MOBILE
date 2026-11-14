export 'business_association_bar_band.dart';
export 'business_association_bar_line.dart';
export 'business_association_bar_helpers.dart';
import 'package:bizconnect_mobile/features/community/domain/community_association.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../bloc/community_cubits.dart';
import 'business_association_bar_helpers.dart';
import 'business_association_bar_line.dart';
import 'business_association_bar_band.dart';

class BusinessAssociationBar extends StatefulWidget {
  const BusinessAssociationBar({
    super.key,
    required this.location,
    this.onDark = false,
    this.compact = false,
  });
  final String location;

  /// Translucent variant for the navy hero of the home page.
  final bool onDark;

  /// One text line under a screen title; tapping it lists the associations in a bottom sheet.
  final bool compact;
  @override
  State<BusinessAssociationBar> createState() => _BusinessAssociationBarState();
}

class _BusinessAssociationBarState extends State<BusinessAssociationBar>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<CommunityScopeCubit>().load();
  }

  @override
  void didUpdateWidget(covariant BusinessAssociationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) context.read<CommunityScopeCubit>().load();
  }

  void _select(String tenantId) => selectAssociation(context, widget.location, tenantId);

  Future<void> _pick(CommunityScopeState scope) => pickAssociation(context, widget.location);

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.current;
      final cubit = context.read<CommunityScopeCubit>();
      final onDark = widget.onDark;
      if (widget.compact) {
        return BusinessAssociationBarLine(
          label: scope.failure != null
              ? 'Chưa tải được hiệp hội · Thử lại'
              : current?.name ??
                    (scope.loading
                        ? 'Đang tải hiệp hội…'
                        : 'Chưa tham gia hiệp hội · Tìm hiệp hội'),
          active: current?.membershipStatus == 'ACTIVE',
          canPick: current != null && scope.associations.length > 1,
          onTap: scope.failure != null
              ? cubit.load
              : current == null
              ? (scope.loading ? null : () => context.go(intakePath))
              : scope.associations.length > 1
              ? () => _pick(scope)
              : null,
        );
      }
      final band = scope.failure != null
          ? BusinessAssociationBarBand(
              label: 'Chưa tải được hiệp hội',
              onDark: onDark,
              trailing: TextButton(onPressed: cubit.load, child: const Text('Thử lại')),
            )
          : scope.loading && current == null
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: 24),
              child: LinearProgressIndicator(semanticsLabel: 'Đang tải hiệp hội'),
            )
          : current == null
          ? BusinessAssociationBarBand(
              label: 'Chưa tham gia hiệp hội',
              onDark: onDark,
              trailing: TextButton(
                onPressed: () => context.go(intakePath),
                child: const Text('Tìm hiệp hội'),
              ),
            )
          : scope.associations.length == 1
          ? _BusinessAssociationBarContent(
              current: current,
              onDark: onDark,
              cubit: cubit,
              scope: scope,
            )
          : _BusinessAssociationBarSection(current: current, scope: scope, select: _select);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: onDark ? const Color(0x0FFFFFFF) : AppColors.surface,
          borderRadius: AppRadius.lg,
          border: Border.all(color: onDark ? AppColors.inverseBorder : AppColors.border),
        ),
        child: band,
      );
    },
  );
}

class _BusinessAssociationBarContent extends StatelessWidget {
  const _BusinessAssociationBarContent({
    required this.current,
    required this.onDark,
    required this.cubit,
    required this.scope,
  });

  final CommunityAssociation current;
  final bool onDark;
  final CommunityScopeCubit cubit;

  final CommunityScopeState scope;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final current = this.current;
    final onDark = this.onDark;
    final cubit = this.cubit;
    final scope = this.scope;
    return BusinessAssociationBarBand(
      label: current.name,
      status: current.membershipStatus,
      onDark: onDark,
      trailing: PopupMenuButton<String>(
        clipBehavior: Clip.antiAlias,
        tooltip: 'Các hiệp hội của tôi',
        initialValue: current.tenantId,
        icon: Icon(
          Icons.unfold_more_rounded,
          color: onDark ? AppColors.textInverseMuted : AppColors.textSecondary,
        ),
        itemBuilder: (_) => [
          for (final item in scope.associations)
            CheckedPopupMenuItem(
              value: item.tenantId,
              checked: item.tenantId == current.tenantId,
              child: Text('${item.name} · ${businessAssociationBarStatus(item.membershipStatus)}'),
            ),
        ],
        onSelected: cubit.select,
      ),
    );
  }
}

class _BusinessAssociationBarSection extends StatelessWidget {
  const _BusinessAssociationBarSection({
    required this.current,
    required this.scope,
    required this.select,
  });

  final CommunityAssociation current;

  final CommunityScopeState scope;

  final void Function(String) select;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final current = this.current;
    final scope = this.scope;
    final select = this.select;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s2),
      child: DropdownButtonFormField<String>(
        itemHeight: null,
        key: ValueKey(current.tenantId),
        initialValue: current.tenantId,
        isExpanded: true,
        isDense: true,
        icon: Icon(Icons.unfold_more_rounded, color: AppColors.textSecondary),
        decoration: const InputDecoration(
          labelText: 'Hiệp hội đang xem',
          isDense: true,
          prefixIcon: Icon(Icons.groups_outlined, size: 20),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        items: [
          for (final item in scope.associations)
            DropdownMenuItem(
              value: item.tenantId,
              child: Text(
                '${item.name} · ${businessAssociationBarStatus(item.membershipStatus)}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) {
          if (value != null) select(value);
        },
      ),
    );
  }
}
