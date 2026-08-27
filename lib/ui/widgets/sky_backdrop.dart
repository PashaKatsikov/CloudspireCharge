import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/palette.dart';

/// Procedural sky used behind every screen: cheap to draw, never repeats
/// exactly, and needs no extra image assets.
class SkyBackdrop extends StatefulWidget {
  const SkyBackdrop({super.key, this.animate = true, this.brightness = 1});

  final bool animate;

  /// 0.85 dims the sky for dense screens, 1.1 lifts it for the home scene.
  final double brightness;

  @override
  State<SkyBackdrop> createState() => _SkyBackdropState();
}

class _SkyBackdropState extends State<SkyBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 90),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(SkyBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) => CustomPaint(
          painter: _SkyPainter(
            t: _controller.value,
            brightness: widget.brightness,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _Cloud {
  const _Cloud(this.y, this.scale, this.speed, this.opacity, this.phase);

  final double y;
  final double scale;
  final double speed;
  final double opacity;
  final double phase;
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.t, required this.brightness});

  final double t;
  final double brightness;

  static final List<_Cloud> _clouds = <_Cloud>[
    const _Cloud(0.08, 1.35, 0.35, 0.55, 0.10),
    const _Cloud(0.19, 0.85, 0.55, 0.40, 0.62),
    const _Cloud(0.31, 1.60, 0.22, 0.48, 0.34),
    const _Cloud(0.44, 1.00, 0.45, 0.35, 0.88),
    const _Cloud(0.57, 1.90, 0.18, 0.52, 0.05),
    const _Cloud(0.68, 1.15, 0.40, 0.38, 0.50),
    const _Cloud(0.80, 2.20, 0.14, 0.60, 0.72),
    const _Cloud(0.92, 1.45, 0.28, 0.68, 0.20),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 1 || size.height < 1) return;
    final Rect rect = Offset.zero & size;
    final double unit = math.min(size.width, size.height);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            _lift(Palette.skyTop),
            _lift(Palette.skyMid),
            _lift(Palette.skyLow),
            _lift(Palette.skyHaze),
          ],
          stops: const <double>[0, 0.34, 0.68, 1],
        ).createShader(rect),
    );

    // Sun glow behind the clouds. Sized from the short side so landscape
    // does not fill the whole frame with a white blob.
    final Offset sun = Offset(size.width * 0.78, size.height * 0.18);
    final double sunRadius = unit * 0.55;
    canvas.drawCircle(
      sun,
      sunRadius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFF6D8).withValues(alpha: 0.55),
            const Color(0xFFFFF6D8).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: sunRadius)),
    );

    for (final _Cloud cloud in _clouds) {
      final double travel = (t * cloud.speed + cloud.phase) % 1.0;
      final double x = size.width * (1.35 * travel - 0.2);
      _drawCloud(
        canvas,
        Offset(x, size.height * cloud.y),
        unit * 0.22 * cloud.scale,
        cloud.opacity,
      );
    }
  }

  Color _lift(Color base) {
    if (brightness == 1) return base;
    return Color.lerp(base, Colors.white, (brightness - 1).clamp(0.0, 0.5)) ??
        base;
  }

  void _drawCloud(Canvas canvas, Offset center, double radius, double alpha) {
    final Paint paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, radius * 0.28);

    const List<Offset> puffs = <Offset>[
      Offset(-1.05, 0.18),
      Offset(-0.45, -0.22),
      Offset(0.18, -0.32),
      Offset(0.82, -0.05),
      Offset(1.35, 0.22),
      Offset(0.0, 0.25),
    ];
    const List<double> scales = <double>[0.55, 0.78, 0.95, 0.72, 0.5, 0.85];

    for (int i = 0; i < puffs.length; i++) {
      canvas.drawCircle(
        center + Offset(puffs[i].dx * radius, puffs[i].dy * radius),
        radius * scales[i],
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.brightness != brightness;
}

/// Soft radial glow used to make gold accents feel lit.
class Glow extends StatelessWidget {
  const Glow({
    super.key,
    required this.child,
    this.color = Palette.goldLight,
    this.radius = 26,
    this.intensity = 0.55,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: color.withValues(alpha: intensity),
            blurRadius: radius,
            spreadRadius: radius * 0.12,
          ),
        ],
      ),
      child: child,
    );
  }
}

double sineWave(double t, {double from = 0, double to = 1}) =>
    from + (to - from) * (0.5 + 0.5 * math.sin(t * math.pi * 2));
