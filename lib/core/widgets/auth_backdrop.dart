import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/appearance.dart';

/// Signed-out pages: soft green light that drifts slowly behind the form (no tilt or rotation).
/// Still when the system asks for reduced motion, and under `flutter test` so settling finishes.
class AuthBackdrop extends StatefulWidget {
  const AuthBackdrop({super.key, required this.child});
  final Widget child;

  @override
  State<AuthBackdrop> createState() => _AuthBackdropState();
}

class _AuthBackdropState extends State<AuthBackdrop> with SingleTickerProviderStateMixin {
  static final _underTest = Platform.environment.containsKey('FLUTTER_TEST');
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = _underTest || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GlowPainter(_motion, dark: AppColors.isDark, palette: AppColors.palette),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.motion, {required this.dark, required this.palette}) : super(repaint: motion);
  final Animation<double> motion;
  final bool dark;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final t = motion.value * 2 * math.pi;
    final w = size.width, h = size.height;
    final strength = dark ? .20 : .16;
    // Three lights on slow, out-of-phase loops: top right, left middle, bottom.
    final glows = [
      (
        Offset(w * (.82 + .10 * math.sin(t)), h * (.10 + .05 * math.cos(t))),
        w * .75,
        palette.primary,
      ),
      (
        Offset(w * (.10 + .12 * math.cos(t + 2)), h * (.48 + .08 * math.sin(t + 2))),
        w * .65,
        palette.accent,
      ),
      (
        Offset(w * (.65 + .15 * math.sin(t + 4)), h * (.95 + .04 * math.cos(t + 4))),
        w * .80,
        palette.primary,
      ),
    ];
    for (final (center, radius, color) in glows) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.dark != dark || old.palette != palette;
}

/// Sun / moon button switching between light and dark appearance (saved on the device).
class AppearanceToggle extends StatelessWidget {
  const AppearanceToggle({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final appearance = AppearanceScope.maybeOf(context);
    if (appearance == null) return const SizedBox.shrink();
    final dark = AppColors.isDark;
    return IconButton(
      tooltip: dark ? 'Chuyển sang giao diện sáng' : 'Chuyển sang giao diện tối',
      color: color ?? AppColors.textSecondary,
      onPressed: () => appearance.choose(dark ? ThemeMode.light : ThemeMode.dark),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Icon(
          dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          key: ValueKey(dark),
        ),
      ),
    );
  }
}
