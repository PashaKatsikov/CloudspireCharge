import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../aether/aether_router.dart';
import '../../aether/veil/aether_models.dart';
import '../../aether/surfaces/aether_portal.dart';
import '../../aether/surfaces/bonus_invite.dart';
import '../../aether/surfaces/signal_gap_page.dart';
import '../../core/dawn_herald.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../shell/root_shell.dart';
import 'boot_controller.dart';

/// The splash. Works in both orientations; the game locks to portrait right
/// after this screen hands over.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key, this.router});

  final AetherRouter? router;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  /// After the first real work (~25%), cruise toward 80% over this window.
  static const int _cruiseMs = 4000;
  static const double _cruiseFrom = 0.25;
  static const double _cruiseTo = 0.80;

  /// Snap the last 20% only once boot is actually done.
  static const int _finishMs = 420;

  late final BootController _boot;
  late final Ticker _ticker;
  late final AnimationController _shine;

  final Stopwatch _clock = Stopwatch();
  double _shown = 0;
  bool _handedOver = false;
  int? _cruiseOriginMs;
  int? _finishOriginMs;
  double? _finishFrom;

  @override
  void initState() {
    super.initState();
    _boot = BootController(context, router: widget.router)
      ..addListener(_onBootChanged);
    _shine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _clock.start();
    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _boot.start();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shine.dispose();
    _boot
      ..removeListener(_onBootChanged)
      ..dispose();
    super.dispose();
  }

  void _onBootChanged() => setState(() {});

  void _onTick(Duration _) {
    if (_handedOver) return;

    // Offline: do not wait for the bar. Boot already finished vault/agent
    // in main() and the remaining splash steps; Retry re-runs LoadingScreen.
    if (_boot.finished && _boot.destination is SignalGapNest) {
      _launch();
      return;
    }

    final double target = _displayTarget();
    setState(() => _shown = target);

    if (_boot.finished && _shown >= 0.995) {
      setState(() => _shown = 1);
      if (_handedOver) return;
      _handedOver = true;
      _ticker.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_goToApp());
      });
    }
  }

  double _displayTarget() {
    if (!_boot.finished) {
      final double real = _boot.progress;
      if (real < _cruiseFrom) {
        _cruiseOriginMs = null;
        return real;
      }
      _cruiseOriginMs ??= _clock.elapsedMilliseconds;
      final double t =
          ((_clock.elapsedMilliseconds - _cruiseOriginMs!) / _cruiseMs).clamp(
            0.0,
            1.0,
          );
      return _cruiseFrom + (_cruiseTo - _cruiseFrom) * t;
    }

    _finishFrom ??= _shown;
    _finishOriginMs ??= _clock.elapsedMilliseconds;
    final double t =
        ((_clock.elapsedMilliseconds - _finishOriginMs!) / _finishMs).clamp(
          0.0,
          1.0,
        );
    final double eased = Curves.easeOutCubic.transform(t);
    return _finishFrom! + (1.0 - _finishFrom!) * eased;
  }

  void _launch() {
    if (_handedOver) return;
    _handedOver = true;
    _ticker.stop();
    unawaited(_goToApp());
  }

  Future<void> _goToApp() async {
    if (!mounted) return;
    final AetherRouter? router = widget.router;
    final OrbitDestination destination = _boot.destination;

    if (destination is SignalGapNest && router != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SignalGapPage(
            probe: router.probe,
            retryBuilder: (_) => LoadingScreen(router: router),
          ),
        ),
      );
      return;
    }

    if (destination is AetherNest && router != null) {
      await DawnHerald.instance.silence();
      await router.armRemoteSignals();
      if (!mounted) return;

      Widget portalBuilder(BuildContext _) => AetherPortal(
        url: destination.url,
        coldLaunch: destination.coldLaunch,
        vault: router.vault,
        notifications: router.notifications,
        probe: router.probe,
        agent: router.agent,
      );

      if (router.vault.shouldShowPushInvite &&
          await router.notifications.canOfferPermission()) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => BonusInvite(
              vault: router.vault,
              notifications: router.notifications,
              nextBuilder: portalBuilder,
              onTokenReady: router.notePushToken,
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: portalBuilder));
      return;
    }

    final AppState? state = _boot.appState;
    if (state == null || !mounted) return;
    await DawnHerald.instance.bind(state.settings);
    if (!mounted) return;
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ]);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, _, _) => ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const RootShell(),
        ),
        transitionsBuilder: (_, Animation<double> animation, _, Widget child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            ),
      ),
    );
  }

  int get _percent => _shown >= 0.995 ? 100 : (_shown * 100).floor();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.skyMid,
      body: OrientationBuilder(
        builder: (BuildContext context, Orientation orientation) {
          final bool portrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                portrait
                    ? 'assets/Vertical_Loading_Screen.webp'
                    : 'assets/Horizontal_Loading_Screen.webp',
                fit: BoxFit.cover,
                alignment: portrait ? Alignment.topCenter : Alignment.center,
                filterQuality: FilterQuality.medium,
              ),
              const _BottomScrim(),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: portrait ? 28 : 64,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const _LoadingCaption(),
                            const SizedBox(height: 14),
                            _ProgressBar(value: _shown, shine: _shine),
                            const SizedBox(height: 12),
                            Text(
                              '$_percent%',
                              style: const TextStyle(
                                fontFamily: AppTheme.display,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                color: Colors.white,
                                shadows: <Shadow>[
                                  Shadow(
                                    blurRadius: 10,
                                    color: Palette.deep,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: portrait ? 26 : 6),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BottomScrim extends StatelessWidget {
  const _BottomScrim();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.center,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x00000000), Color(0x662C4C7C)],
        ),
      ),
    );
  }
}

class _LoadingCaption extends StatefulWidget {
  const _LoadingCaption();

  @override
  State<_LoadingCaption> createState() => _LoadingCaptionState();
}

class _LoadingCaptionState extends State<_LoadingCaption>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _dots,
      builder: (BuildContext context, _) {
        final int count = (_dots.value * 4).floor() % 4;
        return Text(
          'Loading${'.' * count}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.display,
            fontSize: 26,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
            color: Colors.white,
            shadows: <Shadow>[
              Shadow(
                blurRadius: 16,
                color: Palette.storm,
                offset: Offset(0, 2),
              ),
              Shadow(blurRadius: 30, color: Palette.deep),
            ],
          ),
        );
      },
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.shine});

  final double value;
  final Animation<double> shine;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: AnimatedBuilder(
        animation: shine,
        builder: (BuildContext context, _) => CustomPaint(
          painter: _ProgressPainter(value: value, shine: shine.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({required this.value, required this.shine});

  final double value;
  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect track = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );

    canvas.drawRRect(
      track.shift(const Offset(0, 2)),
      Paint()
        ..color = Palette.deep.withValues(alpha: 0.28)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
    );

    canvas.drawRRect(
      track,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xCC0E2A5C), Color(0xAA20407A)],
        ).createShader(rect),
    );

    final double inset = 3;
    final Rect innerRect = rect.deflate(inset);
    final double fillWidth = innerRect.width * value.clamp(0.0, 1.0);

    if (fillWidth > 0.5) {
      // Fill always grows from the left edge towards the right.
      final Rect fillRect = Rect.fromLTWH(
        innerRect.left,
        innerRect.top,
        fillWidth,
        innerRect.height,
      );
      final RRect fill = RRect.fromRectAndRadius(
        fillRect,
        Radius.circular(innerRect.height / 2),
      );

      canvas.drawRRect(
        fill,
        Paint()
          ..shader =
              const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: <Color>[
                  Palette.boltGlow,
                  Palette.bolt,
                  Palette.goldLight,
                  Palette.gold,
                ],
                stops: <double>[0, 0.35, 0.78, 1],
              ).createShader(
                Rect.fromLTWH(
                  innerRect.left,
                  innerRect.top,
                  math.max(fillWidth, 1),
                  innerRect.height,
                ),
              ),
      );

      canvas.save();
      canvas.clipRRect(fill);
      final double sweep = (shine * 1.6 - 0.3) * fillRect.width;
      canvas.drawRect(
        Rect.fromLTWH(
          fillRect.left + sweep - 40,
          fillRect.top,
          80,
          fillRect.height,
        ),
        Paint()
          ..shader =
              const LinearGradient(
                colors: <Color>[
                  Color(0x00FFFFFF),
                  Color(0x88FFFFFF),
                  Color(0x00FFFFFF),
                ],
              ).createShader(
                Rect.fromLTWH(
                  fillRect.left + sweep - 40,
                  fillRect.top,
                  80,
                  fillRect.height,
                ),
              ),
      );
      canvas.restore();

      canvas.drawRRect(
        fill,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.6),
      );
    }

    canvas.drawRRect(
      track.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFE9AE), Palette.gold, Color(0xFFFFE9AE)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.shine != shine;
}
