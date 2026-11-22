import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../bloc/community_blocs.dart';

/// Switches the association in view; a sub-page of Community or B2B returns to its section root
/// because its records belong to the previous association.
void selectAssociation(BuildContext context, String location, String tenantId) {
  final bloc = context.read<CommunityScopeBloc>();
  if (tenantId == bloc.state.current?.tenantId) return;
  bloc.add(CommunityScopeSelectRequested(tenantId));
  if (location.startsWith('/community/') || location.startsWith('/networking/')) {
    context.go(location.split('/').take(3).join('/'));
  }
}

/// Lists the Company's associations in a sheet and switches to the one picked.
Future<void> pickAssociation(BuildContext context, String location) async {
  final scope = context.read<CommunityScopeBloc>().state;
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
                subtitle: Text(businessAssociationBarStatus(item.membershipStatus)),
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
  if (picked != null && context.mounted) selectAssociation(context, location, picked);
}

/// Label of a membership status in the association picker and header.
String associationStatusLabel(String value) => businessAssociationBarStatus(value);

String businessAssociationBarStatus(String value) => switch (value) {
  'ACTIVE' => 'Đang hoạt động',
  'PENDING_FEE' => 'Chờ đóng phí',
  'SUSPENDED' => 'Tạm ngưng',
  'EXPIRED' => 'Hết hạn',
  'CANCELLED' => 'Đã chấm dứt',
  _ => 'Chưa xác định',
};
