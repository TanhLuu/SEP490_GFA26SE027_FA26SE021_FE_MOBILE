import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

/// Signing out of BizConnect: on this phone, or on every device of the account.
class CompanySignOut extends StatelessWidget {
  const CompanySignOut({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.dangerSurface,
    borderRadius: const BorderRadius.all(Radius.circular(16)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () async {
        final bloc = context.read<AuthBloc>();
        final allDevices = await showModalBottomSheet<bool>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Đăng xuất?', style: AppTypography.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Bạn sẽ cần đăng nhập lại để tiếp tục sử dụng BizConnect.',
                    style: AppTypography.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.dangerAction),
                    onPressed: () => Navigator.of(sheet).pop(false),
                    child: const Text('Đăng xuất trên điện thoại này'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(sheet).pop(true),
                    child: const Text('Đăng xuất khỏi mọi thiết bị'),
                  ),
                  const SizedBox(height: 4),
                  TextButton(onPressed: () => Navigator.of(sheet).pop(), child: const Text('Hủy')),
                ],
              ),
            ),
          ),
        );
        if (allDevices != null) bloc.add(AuthLogoutRequested(allDevices: allDevices));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Đăng xuất',
            style: AppTypography.bodySemiBold.copyWith(fontSize: 16, color: AppColors.dangerAction),
          ),
        ),
      ),
    ),
  );
}
