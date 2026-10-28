import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

/// The navy and champagne network motif shared with the Business web workspace.
class BrandSurface extends StatefulWidget {
  const BrandSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.repeat = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool repeat;

  @override
  State<BrandSurface> createState() => _BrandSurfaceState();
}

class _BrandSurfaceState extends State<BrandSurface> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled) {
      _motion.stop();
      _motion.value = 1;
    } else if (!_motion.isAnimating) {
      if (widget.repeat) {
        _motion.repeat(reverse: true);
      } else if (!_motion.isCompleted) {
        _motion.forward();
      }
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(borderRadius: AppRadius.xxl, boxShadow: [AppColors.cardShadowSoft]),
    child: ClipRRect(
      borderRadius: AppRadius.xxl,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _NetworkPainter(AppColors.accentOnDark, _motion)),
              ),
            ),
            Padding(padding: widget.padding, child: widget.child),
          ],
        ),
      ),
    ),
  );
}

class _NetworkPainter extends CustomPainter {
  _NetworkPainter(this.color, this.motion) : super(repaint: motion);
  final Color color;
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width - 60, size.height * .45);
    final line = Paint()
      ..color = color.withValues(alpha: .15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final progress = Curves.easeInOutSine.transform(motion.value);
    canvas.drawCircle(origin, 60 + 10 * progress, line);
    canvas.drawCircle(origin, 100 + 15 * progress, line);
    final nodes = [
      origin + const Offset(-64, -30),
      origin + const Offset(8, -65),
      origin + const Offset(66, -18),
      origin + const Offset(38, 61),
      origin + const Offset(-45, 53),
    ];
    final path = Path()..moveTo(nodes.first.dx, nodes.first.dy);
    for (final point in nodes.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas.drawPath(path, line);
    canvas.drawLine(nodes[0], nodes[3], line);
    canvas.drawLine(nodes[1], nodes[4], line);
    for (final point in nodes) {
      canvas.drawCircle(point, 7, Paint()..color = color.withValues(alpha: .07));
      canvas.drawCircle(point, 2.5, Paint()..color = color.withValues(alpha: .4));
    }
    if (motion.value > 0 && motion.value < 1) {
      final travel = progress * nodes.length;
      final index = travel.floor() % nodes.length;
      final point = Offset.lerp(nodes[index], nodes[(index + 1) % nodes.length], travel % 1)!;
      final opacity = (1 - (2 * motion.value - 1).abs()).clamp(0.0, 1.0);
      canvas.drawCircle(point, 10, Paint()..color = color.withValues(alpha: .12 * opacity));
      canvas.drawCircle(point, 3, Paint()..color = color.withValues(alpha: .9 * opacity));
    }
  }

  @override
  bool shouldRepaint(_NetworkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.motion != motion;
}
