import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/presentation/auth_route_paths.dart';

const _highlights = [
  (
    icon: Icons.apartment_outlined,
    title: 'Hiệp hội & hội viên',
    text: 'Theo dõi hoạt động của hiệp hội mà doanh nghiệp bạn tham gia.',
  ),
  (
    icon: Icons.event_outlined,
    title: 'Sự kiện',
    text: 'Cập nhật và tham gia các sự kiện của cộng đồng hội viên.',
  ),
  (
    icon: Icons.hub_outlined,
    title: 'Kết nối B2B',
    text: 'Mở rộng cơ hội giao thương với doanh nghiệp trong mạng lưới.',
  ),
];

/// Single welcome screen shown to visitors without a session (no onboarding carousel). Positions
/// the mobile app for business representatives; admin roles use BizConnect Web.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The introduction scrolls on short screens; the actions below stay pinned.
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.s6,
                      AppSpacing.screen,
                      AppSpacing.s4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _WelcomeHero(),
                        const SizedBox(height: AppSpacing.s6),
                        Text(
                          'Dành cho doanh nghiệp hội viên',
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s3),
                        for (final item in _highlights)
                          _Highlight(icon: item.icon, title: item.title, text: item.text),
                      ],
                    ),
                  ),
                ),
                const _WelcomeActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeActions extends StatelessWidget {
  const _WelcomeActions();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.s4,
          AppSpacing.screen,
          AppSpacing.s4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LoadingButton(label: 'Đăng nhập', onPressed: () => context.push(AuthRoutePaths.login)),
            const SizedBox(height: AppSpacing.s3),
            LoadingButton(
              label: 'Tạo tài khoản',
              variant: LoadingButtonVariant.outline,
              onPressed: () => context.push(AuthRoutePaths.register),
            ),
            const SizedBox(height: AppSpacing.s3),
            const Text(
              'Ứng dụng dành cho đại diện doanh nghiệp. '
              'Quản trị nền tảng và hiệp hội sử dụng BizConnect Web.',
              style: AppTypography.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Highlight extends StatelessWidget {
  const _Highlight({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.primarySubtle,
                borderRadius: AppRadius.md,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s2),
                child: Icon(icon, size: 22, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodySemiBold),
                  const SizedBox(height: AppSpacing.s1),
                  Text(text, style: AppTypography.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Brand panel at the top of Welcome (solid primary surface; white text meets AA contrast).
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.xl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandMark(inverse: true),
            const SizedBox(height: AppSpacing.s8),
            Semantics(
              header: true,
              child: Text(
                'Kết nối doanh nghiệp.\nMở rộng cơ hội.',
                style: AppTypography.display.copyWith(color: AppColors.onPrimary),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              'BizConnect giúp doanh nghiệp hội viên đồng hành cùng hiệp hội, '
              'tham gia sự kiện và tìm kiếm cơ hội giao thương B2B.',
              style: AppTypography.bodyLarge.copyWith(color: AppColors.onPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
