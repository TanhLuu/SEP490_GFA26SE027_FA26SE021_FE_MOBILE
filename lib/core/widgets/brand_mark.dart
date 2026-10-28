import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// BizConnect logo mark + wordmark. [inverse] is for the primary-colored brand panel.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.inverse = false,
    this.business = false,
    this.landing = false,
    this.foregroundColor,
  });

  final bool inverse;
  final bool business;
  final bool landing;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final foreground =
        foregroundColor ??
        (landing && !AppColors.isDark
            ? AppColors.landingBrandInk
            : inverse
            ? AppColors.textInverse
            : AppColors.textPrimary);
    return Semantics(
      label: 'BizConnect',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: business ? 36 : 32,
            height: business ? 36 : 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: landing
                  ? AppColors.landingBrandBlue
                  : business
                  ? null
                  : inverse
                  ? AppColors.authLogoFill
                  : AppColors.primary,
              gradient: business
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.logoGradient,
                      stops: [0, .55, 1],
                    )
                  : null,
              border: inverse
                  ? Border.all(color: business ? AppColors.inverseBorder : AppColors.authLogoBorder)
                  : null,
              borderRadius: BorderRadius.all(
                Radius.circular(
                  business
                      ? 16
                      : inverse || landing
                      ? 0
                      : 12,
                ),
              ),
              boxShadow: inverse ? null : [AppColors.cardShadow],
            ),
            child: business
                ? CustomPaint(
                    size: const Size.square(20),
                    painter: _WebNetworkMark(AppColors.textInverse),
                  )
                : Text(
                    'BC',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 12,
                      letterSpacing: 1,
                      color: landing ? AppPalette.light.onPrimary : AppColors.textInverse,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            'BizConnect',
            style: AppTypography.titleSmall.copyWith(
              fontFamily: business ? AppTypography.family : 'serif',
              fontSize: 18,
              color: foreground,
              fontWeight: business
                  ? FontWeight.w700
                  : landing
                  ? FontWeight.w400
                  : FontWeight.w500,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact geometry of Web's Icon(name: 'network'), in its original 24px viewBox.
class _WebNetworkMark extends CustomPainter {
  const _WebNetworkMark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final center in [const Offset(6, 6), const Offset(18, 6), const Offset(12, 18)]) {
      canvas.drawCircle(center, 2.5, stroke);
    }
    canvas.drawLine(const Offset(8.5, 6), const Offset(15.5, 6), stroke);
    canvas.drawLine(const Offset(7.3, 8.2), const Offset(10.7, 15.8), stroke);
    canvas.drawLine(const Offset(16.7, 8.2), const Offset(13.3, 15.8), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WebNetworkMark oldDelegate) => oldDelegate.color != color;
}
