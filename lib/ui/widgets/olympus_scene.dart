import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/art.dart';
import '../../core/palette.dart';

/// The living illustration of Olympus.
///
/// The horizon of clouds never moves; the temple does. At zero restoration
/// only the dome breaks the surface of a grey storm sea, and every finished
/// structure lifts the sanctuary higher into warm, saturated daylight.
class OlympusSceneView extends StatefulWidget {
  const OlympusSceneView({
    super.key,
    required this.restoration,
    required this.builtCount,
    required this.totalStructures,
    required this.boltsLit,
    this.animate = true,
  });

  final double restoration;
  final int builtCount;
  final int totalStructures;
  final int boltsLit;
  final bool animate;

  /// Fraction of the scene height where the sea of clouds sits.
  static const double horizon = 0.70;

  @override
  State<OlympusSceneView> createState() => _OlympusSceneViewState();
}

class _OlympusSceneViewState extends State<OlympusSceneView>
    with TickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
  late final AnimationController _flicker = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _drift.repeat();
      _flicker.repeat();
    }
  }

  @override
  void didUpdateWidget(OlympusSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_drift.isAnimating) {
      _drift.repeat();
      _flicker.repeat();
    } else if (!widget.animate && _drift.isAnimating) {
      _drift.stop();
      _flicker.stop();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double clarity = widget.restoration.clamp(0.0, 1.0);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double w = constraints.maxWidth;
          final double h = constraints.maxHeight;
          final double horizon = h * OlympusSceneView.horizon;

          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: clarity, end: clarity),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double c, _) {
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  _Backdrop(clarity: c),
                  _Rays(clarity: c, width: w, height: h, horizon: horizon),
                  _Temple(clarity: c, width: w, height: h, horizon: horizon),
                  _CloudSea(
                    drift: _drift,
                    clarity: c,
                    width: w,
                    height: h,
                    horizon: horizon,
                  ),
                  if (c < 0.98) _StormVeil(clarity: c),
                  if (widget.boltsLit > 0)
                    _Bolts(
                      flicker: _flicker,
                      count: widget.boltsLit,
                      width: w,
                      height: h,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.clarity});

  final double clarity;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(_grade(clarity)),
      child: Image.asset(
        Art.heaven,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.1),
        filterQuality: FilterQuality.medium,
      ),
    );
  }

  /// Drains the colour and the light out of the sky while Olympus is in ruin.
  static List<double> _grade(double clarity) {
    final double s = 0.30 + 0.70 * clarity;
    final double b = 0.82 + 0.18 * clarity;
    const double lr = 0.2126;
    const double lg = 0.7152;
    const double lb = 0.0722;
    return <double>[
      (lr + (1 - lr) * s) * b, lg * (1 - s) * b, lb * (1 - s) * b, 0, 0, //
      lr * (1 - s) * b, (lg + (1 - lg) * s) * b, lb * (1 - s) * b, 0, 0, //
      lr * (1 - s) * b, lg * (1 - s) * b, (lb + (1 - lb) * s) * b, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }
}

class _Rays extends StatelessWidget {
  const _Rays({
    required this.clarity,
    required this.width,
    required this.height,
    required this.horizon,
  });

  final double clarity;
  final double width;
  final double height;
  final double horizon;

  @override
  Widget build(BuildContext context) {
    if (clarity < 0.02) return const SizedBox.shrink();
    final double rayHeight = horizon * 1.35;
    final double rayWidth = rayHeight * 0.45;
    return Positioned(
      left: (width - rayWidth) / 2,
      top: horizon - rayHeight * 0.92,
      width: rayWidth,
      height: rayHeight,
      child: Opacity(
        opacity: 0.18 + 0.62 * clarity,
        child: Image.asset(
          Art.rays,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _Temple extends StatelessWidget {
  const _Temple({
    required this.clarity,
    required this.width,
    required this.height,
    required this.horizon,
  });

  final double clarity;
  final double width;
  final double height;
  final double horizon;

  /// Aspect of the trimmed sprite (752 x 1341).
  static const double _aspect = 752 / 1341;

  @override
  Widget build(BuildContext context) {
    final double templeHeight = height * 0.68;
    final double templeWidth = templeHeight * _aspect;

    // At zero the dome alone breaks the surface; at full the stairs rest on
    // the clouds.
    final double sunk = 1 - clarity;
    final double baseY =
        horizon + height * 0.03 + templeHeight * 0.74 * sunk * sunk;
    final double top = baseY - templeHeight;

    return Positioned(
      left: (width - templeWidth) / 2,
      top: top,
      width: templeWidth,
      height: templeHeight,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect rect) {
          // Anything under the cloud line is still inside the storm.
          final double line = ((horizon - top) / templeHeight).clamp(0.0, 1.0);
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const <Color>[
              Color(0xFFFFFFFF),
              Color(0xFFFFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: <double>[
              0,
              (line - 0.01).clamp(0.0, 1.0),
              (line + 0.09).clamp(0.0, 1.0),
            ],
          ).createShader(rect);
        },
        child: ColorFiltered(
          colorFilter: ColorFilter.matrix(_saturation(0.18 + 0.82 * clarity)),
          child: Image.asset(
            Art.temple,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }

  static List<double> _saturation(double value) {
    const double lr = 0.2126;
    const double lg = 0.7152;
    const double lb = 0.0722;
    final double s = value.clamp(0.0, 1.0);
    return <double>[
      lr + (1 - lr) * s, lg * (1 - s), lb * (1 - s), 0, 0, //
      lr * (1 - s), lg + (1 - lg) * s, lb * (1 - s), 0, 0, //
      lr * (1 - s), lg * (1 - s), lb + (1 - lb) * s, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }
}

class _CloudSea extends StatelessWidget {
  const _CloudSea({
    required this.drift,
    required this.clarity,
    required this.width,
    required this.height,
    required this.horizon,
  });

  final Animation<double> drift;
  final double clarity;
  final double width;
  final double height;
  final double horizon;

  static const double _aspect = 709 / 533;

  @override
  Widget build(BuildContext context) {
    final double puffWidth = width * 0.40;
    final double puffHeight = puffWidth / _aspect;
    final Color tint = Color.lerp(
      const Color(0xFFB9C7DA),
      Colors.white,
      clarity,
    )!;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: drift,
        builder: (BuildContext context, _) {
          final List<Widget> puffs = <Widget>[];
          for (int row = 0; row < 3; row++) {
            final double speed = 0.55 + row * 0.4;
            final double phase = (drift.value * speed + row * 0.43) % 1.0;
            final double y =
                horizon - puffHeight * 0.55 + row * puffHeight * 0.46;
            for (int i = -1; i <= 3; i++) {
              // Deterministic jitter keeps the sea from looking like a row of
              // identical stamps.
              final double noise = ((row * 7 + i * 13) % 5) / 5;
              final double scale = 1 + row * 0.22 + noise * 0.18;
              puffs.add(
                Positioned(
                  left: (i + phase) * puffWidth * 0.72 - puffWidth * 0.4,
                  top: y + puffHeight * (noise - 0.5) * 0.22,
                  width: puffWidth * scale,
                  height: puffHeight * scale,
                  child: Image.asset(
                    Art.cloud,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.low,
                    color: clarity > 0.97 ? null : tint,
                    colorBlendMode: BlendMode.modulate,
                  ),
                ),
              );
            }
          }

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: <Widget>[
              // Depth wash so the far clouds read as one continuous sea.
              Positioned(
                left: 0,
                right: 0,
                top: horizon - puffHeight * 0.9,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        tint.withValues(alpha: 0),
                        tint.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                ),
              ),
              ...puffs,
            ],
          );
        },
      ),
    );
  }
}

class _StormVeil extends StatelessWidget {
  const _StormVeil({required this.clarity});

  final double clarity;

  @override
  Widget build(BuildContext context) {
    final double veil = (1 - clarity) * 0.38;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFF3A465C).withValues(alpha: veil),
              const Color(0xFF56657E).withValues(alpha: veil * 0.4),
              const Color(0x00FFFFFF),
            ],
            stops: const <double>[0, 0.4, 0.75],
          ),
        ),
      ),
    );
  }
}

class _Bolts extends StatelessWidget {
  const _Bolts({
    required this.flicker,
    required this.count,
    required this.width,
    required this.height,
  });

  final Animation<double> flicker;
  final int count;
  final double width;
  final double height;

  static const double _aspect = 654 / 1292;

  @override
  Widget build(BuildContext context) {
    final int shown = count.clamp(1, 6);
    final double boltHeight = height * 0.115;
    final double boltWidth = boltHeight * _aspect;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: flicker,
        builder: (BuildContext context, _) {
          return Stack(
            children: List<Widget>.generate(shown, (int i) {
              final double phase = (flicker.value + i / shown) % 1.0;
              final double pulse =
                  0.55 + 0.45 * math.sin(phase * math.pi).abs();
              // Charges hang to the sides, clear of the badges and the temple.
              final bool left = i.isEven;
              final double slot = (i ~/ 2) / math.max(1, (shown + 1) ~/ 2);
              final double x = left
                  ? width * (0.05 + 0.035 * slot)
                  : width * (0.95 - 0.035 * slot) - boltWidth;
              final double y =
                  height * (0.24 + 0.14 * slot) +
                  height * 0.012 * math.sin(flicker.value * math.pi * 2 + i);

              return Positioned(
                left: x,
                top: y,
                width: boltWidth,
                height: boltHeight,
                child: Opacity(
                  opacity: 0.55 + 0.35 * pulse,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Palette.boltGlow.withValues(
                            alpha: 0.4 * pulse,
                          ),
                          blurRadius: boltHeight * 0.4,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      Art.bolt,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
