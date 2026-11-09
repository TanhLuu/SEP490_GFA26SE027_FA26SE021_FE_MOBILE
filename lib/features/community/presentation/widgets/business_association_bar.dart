import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../bloc/community_cubits.dart';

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

  /// Switches the association in view; a sub-page of Community or B2B returns to its section root
  /// because its records belong to the previous association.
  void _select(String tenantId) {
    final cubit = context.read<CommunityScopeCubit>();
    if (tenantId == cubit.state.current?.tenantId) return;
    cubit.select(tenantId);
    if (widget.location.startsWith('/community/') || widget.location.startsWith('/networking/')) {
      context.go(widget.location.split('/').take(3).join('/'));
    }
  }

  Future<void> _pick(CommunityScopeState scope) async {
    final picked = await showModalBottomSheet<String>(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Hiệp hội đang xem', style: AppTypography.titleMedium),
              ),
              for (final item in scope.associations)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  minTileHeight: 60,
                  title: Text(item.name),
                  subtitle: Text(_status(item.membershipStatus)),
                  trailing: item.tenantId == scope.current?.tenantId
                      ? Icon(Icons.check_rounded, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(item.tenantId),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) _select(picked);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.current;
      final cubit = context.read<CommunityScopeCubit>();
      final onDark = widget.onDark;
      if (widget.compact) {
        return _Line(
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
          ? _Band(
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
          ? _Band(
              label: 'Chưa tham gia hiệp hội',
              onDark: onDark,
              trailing: TextButton(
                onPressed: () => context.go(intakePath),
                child: const Text('Tìm hiệp hội'),
              ),
            )
          : scope.associations.length == 1
          ? _Band(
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
                      child: Text('${item.name} · ${_status(item.membershipStatus)}'),
                    ),
                ],
                onSelected: cubit.select,
              ),
            )
          : Padding(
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
                        '${item.name} · ${_status(item.membershipStatus)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) _select(value);
                },
              ),
            );
      return DecoratedBox(
        decoration: BoxDecoration(
          color: onDark ? const Color(0x0FFFFFFF) : AppColors.surface,
          borderRadius: AppRadius.lg,
          border: Border.all(color: onDark ? AppColors.inverseBorder : AppColors.border),
          boxShadow: onDark ? null : [AppColors.cardShadowSoft],
        ),
        child: band,
      );
    },
  );
}

/// One horizontal band: identity expands; narrow layouts use an accessible status dot.
class _Band extends StatelessWidget {
  const _Band({required this.label, required this.onDark, this.status, this.trailing});
  final String label;
  final String? status;
  final bool onDark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final compactStatus =
            bounds.maxWidth < 420 || MediaQuery.textScalerOf(context).scale(14) > 18;
        final badge = status != null && !onDark
            ? StatusBadge(label: _status(status!), tone: statusToneOf(status!))
            : null;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: onDark ? AppColors.accent.withValues(alpha: 0.18) : AppColors.subtle,
                borderRadius: AppRadius.sm,
              ),
              child: Icon(
                Icons.groups_rounded,
                size: 19,
                color: onDark ? AppColors.accent : AppColors.primaryDeep,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status != null)
                    Text(
                      'Hiệp hội đang xem',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11.5,
                        color: onDark ? AppColors.textInverseMuted : AppColors.textMuted,
                      ),
                    ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(
                      fontSize: 14,
                      color: onDark ? AppColors.textInverse : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: AppSpacing.s2),
              if (compactStatus)
                Tooltip(
                  message: _status(status!),
                  child: Semantics(
                    label: 'Trạng thái: ${_status(status!)}',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: StatusBadge.colorOf(statusToneOf(status!)),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                )
              else
                badge,
            ],
            ?trailing,
          ],
        );
      },
    ),
  );
}

/// The association in view as one line: status dot, name and, with several associations, a chevron.
class _Line extends StatelessWidget {
  const _Line({required this.label, required this.active, required this.canPick, this.onTap});
  final String label;
  final bool active;
  final bool canPick;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: canPick ? 'Hiệp hội đang xem: $label. Đổi hiệp hội' : 'Hiệp hội đang xem: $label',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.sm,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? AppColors.accent : AppColors.textPlaceholder,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (canPick) ...[
              const SizedBox(width: 2),
              Icon(Icons.expand_more_rounded, size: 18, color: AppColors.textSecondary),
            ],
          ],
        ),
      ),
    ),
  );
}

String _status(String value) => switch (value) {
  'ACTIVE' => 'Đang hoạt động',
  'PENDING_FEE' => 'Chờ đóng phí',
  'SUSPENDED' => 'Tạm ngưng',
  'EXPIRED' => 'Hết hạn',
  'CANCELLED' => 'Đã chấm dứt',
  _ => 'Chưa xác định',
};
