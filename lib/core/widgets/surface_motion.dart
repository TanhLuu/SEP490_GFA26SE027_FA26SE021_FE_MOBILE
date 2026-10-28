import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// A brief soft reflection across a brand card, followed by a quiet pause.
class SurfaceSheen extends StatefulWidget {
  const SurfaceSheen({super.key, required this.child, this.strength = .09});
  final Widget child;
  final double strength;

  @override
  State<SurfaceSheen> createState() => _SurfaceSheenState();
}

class _SurfaceSheenState extends State<SurfaceSheen> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, duration: const Duration(seconds: 8));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled) {
      _motion.stop();
      _motion.value = 1;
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
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SheenPainter(_motion, AppColors.textInverse, widget.strength),
            ),
          ),
        ),
      ),
    ],
  );
}

class _SheenPainter extends CustomPainter {
  _SheenPainter(this.motion, this.color, this.strength) : super(repaint: motion);
  final Animation<double> motion;
  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    if (motion.value >= .35 || motion.value == 0) return;
    final progress = Curves.easeInOut.transform(motion.value / .35);
    final center = -size.width + progress * size.width * 3;
    final bounds = Rect.fromLTWH(center - size.width * .35, 0, size.width * .7, size.height);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: strength),
            color.withValues(alpha: 0),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheenPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.motion != motion ||
      oldDelegate.strength != strength;
}

/// Small perspective feedback that follows a finger without taking scroll or tap gestures.
class TouchTilt extends StatefulWidget {
  const TouchTilt({super.key, required this.child});
  final Widget child;

  @override
  State<TouchTilt> createState() => _TouchTiltState();
}

class _TouchTiltState extends State<TouchTilt> {
  final _surfaceKey = GlobalKey();
  Offset _tilt = Offset.zero;
  bool _tracking = false;

  void _reset() {
    _tracking = false;
    if (_tilt != Offset.zero) setState(() => _tilt = Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return LayoutBuilder(
      builder: (context, bounds) {
        void update(Offset point) {
          final surface = _surfaceKey.currentContext?.findRenderObject();
          if (surface is! RenderBox || !surface.hasSize || surface.size.isEmpty) return;
          final size = surface.size;
          setState(
            () => _tilt = Offset(
              ((point.dx / size.width) * 2 - 1).clamp(-1.0, 1.0),
              ((point.dy / size.height) * 2 - 1).clamp(-1.0, 1.0),
            ),
          );
        }

        return Listener(
          onPointerDown: (event) {
            _tracking = true;
            update(event.localPosition);
          },
          onPointerMove: (event) {
            if (_tracking) update(event.localPosition);
          },
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: AnimatedContainer(
            key: _surfaceKey,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            transformAlignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateX(-_tilt.dy * .045)
              ..rotateY(_tilt.dx * .045),
            child: widget.child,
          ),
        );
      },
    );
  }
}
