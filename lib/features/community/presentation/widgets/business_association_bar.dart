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
  const BusinessAssociationBar({super.key, required this.location, this.onDark = false});
  final String location;

  /// Translucent variant for the navy hero of the home page.
  final bool onDark;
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

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.current;
      final cubit = context.read<CommunityScopeCubit>();
      final onDark = widget.onDark;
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
                key: ValueKey(current.tenantId),
                initialValue: current.tenantId,
                isExpanded: true,
                isDense: true,
                icon: const Icon(Icons.unfold_more_rounded, color: AppColors.textSecondary),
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
                  if (value == null || value == current.tenantId) return;
                  cubit.select(value);
                  if (widget.location.startsWith('/community/') ||
                      widget.location.startsWith('/networking/')) {
                    context.go(widget.location.split('/').take(3).join('/'));
                  }
                },
              ),
            );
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

/// One-line association row: icon tile, name (or message), membership status, action.
class _Band extends StatelessWidget {
  const _Band({required this.label, required this.onDark, this.status, this.trailing});
  final String label;
  final String? status;
  final bool onDark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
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
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status != null)
                Text(
                  'Hiệp hội đang xem',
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
        if (status != null && !onDark) ...[
          const SizedBox(width: AppSpacing.s2),
          StatusBadge(label: _status(status!), tone: statusToneOf(status!)),
        ],
        ?trailing,
      ],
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
