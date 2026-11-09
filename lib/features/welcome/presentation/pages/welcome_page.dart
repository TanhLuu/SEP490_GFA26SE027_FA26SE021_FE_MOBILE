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
            const Positioned(top: -120, right: -140, child: _Ring(size: 420, alpha: 0.28)),
            const Positioned(top: -60, right: -80, child: _Ring(size: 300, alpha: 0.18)),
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

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.alpha});
  final double size;
  final double alpha;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accent.withValues(alpha: alpha)),
      ),
    ),
  );
}

/// Gold eyebrow, serif headline, promise and the three things the app is for.
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 56),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 28, height: 1, color: AppColors.accent),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'DOANH NGHIỆP HỘI VIÊN',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.eyebrow.copyWith(color: AppColors.accent, letterSpacing: 2.4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            'Kết nối doanh nghiệp.\nMở rộng cơ hội.',
            style: AppTypography.brandTitle.copyWith(
              color: AppColors.textInverse,
              fontSize: 38,
              height: 46 / 38,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Đồng hành cùng hiệp hội, tham gia sự kiện và tìm đối tác giao thương B2B — '
          'tất cả trong một ứng dụng.',
          style: AppTypography.bodyLarge.copyWith(color: AppColors.textInverseMuted),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            for (var i = 0; i < _highlights.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: MergeSemantics(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                    decoration: BoxDecoration(
                      color: const Color(0x0AFFFFFF),
                      borderRadius: const BorderRadius.all(Radius.circular(16)),
                      border: Border.all(color: AppColors.inverseBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_highlights[i].icon, size: 20, color: AppColors.accent),
                        const SizedBox(height: 8),
                        Text(
                          _highlights[i].title,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textInverse,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
