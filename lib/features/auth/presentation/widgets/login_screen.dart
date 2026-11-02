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
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.2,
                colors: [LoginTheme.primary.withValues(alpha: 0.17), LoginTheme.background],
              ),
            ),
            child: SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.s5),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _LoginBrand(),
                          SizedBox(height: roomy ? AppSpacing.s8 : AppSpacing.s5),
                          if (roomy) ...[
                            const _ConnectionHeader(),
                            const SizedBox(height: AppSpacing.s6),
                          ],
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.s5),
                            decoration: BoxDecoration(
                              color: LoginTheme.surface,
                              borderRadius: AppRadius.xxl,
                              border: Border.all(color: LoginTheme.palette.border),
                            ),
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
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 14,
                                color: LoginTheme.palette.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.s2),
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
    decoration: BoxDecoration(
      gradient: LoginTheme.gradient,
      borderRadius: AppRadius.lg,
      boxShadow: [
        BoxShadow(
          color: LoginTheme.primary.withValues(alpha: 0.18),
          blurRadius: AppSpacing.s5,
          offset: const Offset(0, AppSpacing.s2),
        ),
      ],
    ),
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
              padding: const EdgeInsets.only(left: AppSpacing.s8 + 10),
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

class _ConnectionHeader extends StatelessWidget {
  const _ConnectionHeader();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSpacing.s12 * 2,
    child: Stack(
      children: [
        const Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 120,
          child: ExcludeSemantics(child: CustomPaint(painter: _NetworkPainter())),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Kết nối giá trị.\n',
                  style: AppTypography.titleLarge.copyWith(color: LoginTheme.palette.textPrimary),
                ),
                TextSpan(
                  text: 'Mở lối thành công.',
                  style: AppTypography.titleSmall.copyWith(color: LoginTheme.palette.link),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _NetworkPainter extends CustomPainter {
  const _NetworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const nodes = [
      Offset(.1, .25),
      Offset(.55, .08),
      Offset(.95, .32),
      Offset(.48, .52),
      Offset(.12, .88),
      Offset(.85, .9),
    ];
    const edges = [(0, 1), (1, 2), (0, 3), (1, 3), (2, 3), (3, 4), (3, 5), (4, 5), (2, 5)];
    Offset point(int index) => Offset(nodes[index].dx * size.width, nodes[index].dy * size.height);
    final line = Paint()
      ..color = LoginTheme.accent.withValues(alpha: .35)
      ..strokeWidth = 1;
    for (final (a, b) in edges) {
      canvas.drawLine(point(a), point(b), line);
    }
    for (var i = 0; i < nodes.length; i++) {
      canvas.drawCircle(
        point(i),
        i == 3 ? 9 : 4,
        Paint()..color = LoginTheme.primary.withValues(alpha: .65),
      );
      canvas.drawCircle(point(i), i == 3 ? 4 : 2, Paint()..color = LoginTheme.accent);
    }
  }

  @override
  bool shouldRepaint(covariant _NetworkPainter oldDelegate) => false;
}
