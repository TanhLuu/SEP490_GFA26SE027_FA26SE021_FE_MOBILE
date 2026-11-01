import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/presentation/auth_route_paths.dart';

const _highlights = [
  (icon: Icons.groups_outlined, title: 'Hiệp hội & hội viên'),
  (icon: Icons.event_outlined, title: 'Sự kiện cộng đồng'),
  (icon: Icons.work_outline_rounded, title: 'Giao thương B2B'),
];

/// Single welcome screen shown to visitors without a session (no onboarding carousel). Positions
/// the mobile app for business representatives; admin roles use BizConnect Web.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.inverse,
        body: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The introduction scrolls on short screens; the actions below stay pinned.
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(28, top + 32, 28, AppSpacing.s6),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.sizeOf(context).height * 0.52,
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [BrandMark(inverse: true), _WelcomeHero()],
                      ),
                    ),
                  ),
                ),
                const _WelcomeActions(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Gold eyebrow, serif headline, promise and the three things the app is for.
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DOANH NGHIỆP HỘI VIÊN',
          style: AppTypography.eyebrow.copyWith(color: AppColors.accentOnDark),
        ),
        const SizedBox(height: AppSpacing.s4),
        Semantics(
          header: true,
          child: Text(
            'Kết nối doanh nghiệp.\nMở rộng cơ hội.',
            style: AppTypography.brandTitle.copyWith(
              color: AppColors.textInverse,
              fontSize: 32,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Đồng hành cùng hiệp hội, tham gia sự kiện và tìm đối tác giao thương B2B — tất cả trong một ứng dụng.',
          style: AppTypography.bodyLarge.copyWith(color: AppColors.textInverseMuted),
        ),
        const SizedBox(height: AppSpacing.s6),
        for (final item in _highlights)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Text(
              item.title,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textInverse),
            ),
          ),
      ],
    ),
  );
}

class _WelcomeActions extends StatelessWidget {
  const _WelcomeActions();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LoadingButton(
                    label: 'Đăng nhập',
                    onPressed: () => context.push(AuthRoutePaths.login),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  LoadingButton(
                    label: 'Tạo tài khoản',
                    variant: LoadingButtonVariant.outline,
                    onPressed: () => context.push(AuthRoutePaths.register),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  Text(
                    'Ứng dụng dành cho đại diện doanh nghiệp. '
                    'Quản trị nền tảng và hiệp hội sử dụng BizConnect Web.',
                    style: AppTypography.caption.copyWith(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
