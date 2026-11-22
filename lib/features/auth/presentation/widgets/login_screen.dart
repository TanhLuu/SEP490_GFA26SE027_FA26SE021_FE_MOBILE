import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/login_theme.dart';
import '../../../../core/widgets/auth_backdrop.dart';
import '../../../../core/widgets/brand_mark.dart';

/// A mobile, keyboard-safe presentation shell (design D): a plain page with the brand mark, one
/// large statement or title, the form and the footer. Authentication stays in each page.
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

  /// Sign-in shows the BizConnect statement above its title; other pages lead with their title.
  final bool showConnectionHeader;

  @override
  Widget build(BuildContext context) {
    final palette = LoginTheme.palette;
    final roomy = showConnectionHeader && MediaQuery.sizeOf(context).height >= 700;
    return Theme(
      data: LoginTheme.of(context),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: LoginTheme.background,
          body: AuthBackdrop(
            child: SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, AppSpacing.s4, 24, AppSpacing.s6),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _LoginBrand(),
                          SizedBox(height: roomy ? AppSpacing.s12 : AppSpacing.s8),
                          if (roomy) ...[
                            Text(
                              'Doanh nghiệp của bạn,\nmọi hiệp hội, một nơi.',
                              style: AppTypography.brandTitle.copyWith(color: palette.textPrimary),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                          ],
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: (roomy ? AppTypography.titleMedium : AppTypography.brandTitle)
                                  .copyWith(color: palette.textPrimary),
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: AppSpacing.s2),
                            Text(
                              subtitle!,
                              style: AppTypography.bodyMedium.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.s6),
                          child,
                          if (footer != null) ...[
                            const SizedBox(height: AppSpacing.s4),
                            DefaultTextStyle(
                              style: AppTypography.bodyMedium.copyWith(
                                color: palette.textSecondary,
                              ),
                              child: footer!,
                            ),
                          ],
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

/// The surface under a sign-in action: an ink capsule (the button on it is transparent).
class LoginActionSurface extends StatelessWidget {
  const LoginActionSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: LoginTheme.primary, borderRadius: AppRadius.pill),
    child: child,
  );
}

/// The BizConnect logo (the network mark shared with Web), the light/dark switch and the back
/// button when there is one.
class _LoginBrand extends StatelessWidget {
  const _LoginBrand();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const EntryBrandMark(),
      const Spacer(),
      AppearanceToggle(color: LoginTheme.palette.textSecondary),
      if (Navigator.of(context).canPop()) BackButton(color: LoginTheme.palette.textSecondary),
    ],
  );
}
