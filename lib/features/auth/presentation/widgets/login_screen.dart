import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/login_theme.dart';
import '../../../../core/widgets/brand_mark.dart';

/// A mobile, keyboard-safe presentation shell. Authentication stays in LoginPage.
class LoginScreen extends StatelessWidget {
  const LoginScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.footer,
    this.showConnectionHeader = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final bool showConnectionHeader;

  @override
  Widget build(BuildContext context) {
    final roomy = showConnectionHeader && MediaQuery.sizeOf(context).height >= 760;
    return Theme(
      data: LoginTheme.of(context),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: LoginTheme.background,
          body: DecoratedBox(
            decoration: BoxDecoration(color: LoginTheme.background),
            child: SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _LoginBrand(),
                          SizedBox(height: roomy ? AppSpacing.s8 : AppSpacing.s5),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  title,
                                  style: AppTypography.titleLarge.copyWith(
                                    color: LoginTheme.palette.textPrimary,
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: AppSpacing.s2),
                                  Text(
                                    subtitle!,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: LoginTheme.palette.textSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.s6),
                                child,
                                if (footer != null) ...[
                                  const SizedBox(height: AppSpacing.s4),
                                  Divider(color: LoginTheme.palette.border, height: 1),
                                  const SizedBox(height: AppSpacing.s2),
                                  DefaultTextStyle(
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: LoginTheme.palette.textSecondary,
                                    ),
                                    child: footer!,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'Kết nối doanh nghiệp. Mở rộng cơ hội.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.caption.copyWith(
                                    color: LoginTheme.palette.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginActionSurface extends StatelessWidget {
  const LoginActionSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: LoginTheme.palette.primary, borderRadius: AppRadius.lg),
    child: child,
  );
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandMark(landing: true),
            const SizedBox(height: AppSpacing.s1),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s1),
              child: Text(
                'Cộng đồng doanh nghiệp',
                style: AppTypography.caption.copyWith(color: LoginTheme.palette.textSecondary),
              ),
            ),
          ],
        ),
      ),
      if (Navigator.of(context).canPop()) BackButton(color: LoginTheme.palette.textSecondary),
    ],
  );
}
