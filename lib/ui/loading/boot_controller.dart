import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../aether/aether_router.dart';
import '../../aether/veil/aether_models.dart';
import '../../core/art.dart';
import '../../data/portrait_store.dart';
import '../../data/storage.dart';
import '../../state/app_state.dart';

@immutable
class _BootStep {
  const _BootStep(this.label, this.weight, this.run);

  final String label;
  final double weight;
  final Future<void> Function(BootController controller) run;
}

/// Drives the splash progress bar from real work.
///
/// [progress] is a hard ceiling produced by finished steps; the bar can never
/// run ahead of the app, and it only reports 1.0 once every step has returned.
class BootController extends ChangeNotifier {
  BootController(this._context, {this.router});

  final BuildContext _context;
  final AetherRouter? router;

  double _progress = 0;
  String _label = 'Summoning the sky';
  bool _finished = false;
  Object? _error;

  Storage? storage;
  AppState? appState;
  OrbitDestination destination = const SanctumNest();

  double get progress => _progress;
  String get label => _label;
  bool get finished => _finished;
  Object? get error => _error;

  late final List<_BootStep> _steps = <_BootStep>[
    _BootStep('Summoning the sky', 1, (BootController c) async {
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }),
    _BootStep('Painting Olympus', 2, (BootController c) async {
      await c._precacheSplash();
    }),
    _BootStep('Reading the winds', 5, (BootController c) async {
      final AetherRouter? gate = c.router;
      if (gate == null) {
        c.destination = const SanctumNest();
        return;
      }
      try {
        c.destination = await gate.decide(
          onProgress: (double value) {
            c._label = value < 1 ? 'Reading the winds' : 'Ready';
            c.notifyListeners();
          },
        );
      } catch (error, stack) {
        assert(() { debugPrint('Orbit decide failed: $error\n$stack'); return true; }());
        c.destination = gate.vault.route == NimbusLane.sanctum
            ? const SanctumNest()
            : const SignalGapNest(returnToSanctum: false);
      }
    }),
    _BootStep('Reading your ledger', 3, (BootController c) async {
      if (c.destination is! SanctumNest) return;
      try {
        c.storage = await Storage.open();
      } catch (error, stack) {
        assert(() { debugPrint('Boot step "Opening the archives" failed: $error\n$stack'); return true; }());
        c._error = error;
        return;
      }
      PortraitStore? portraits;
      try {
        portraits = await PortraitStore.open();
      } catch (error, stack) {
        assert(() { debugPrint('Portrait store skipped: $error\n$stack'); return true; }());
      }
      final AppState state = AppState(c.storage!, portraits: portraits);
      c.appState = state;
      await state.flush();
      await c._precacheGame();
    }),
    _BootStep('Charging the bolts', 1, (BootController c) async {
      await SchedulerBinding.instance.endOfFrame;
    }),
  ];

  Future<void> start() async {
    final double total = _steps.fold<double>(
      0,
      (double sum, _BootStep s) => sum + s.weight,
    );
    double done = 0;

    for (final _BootStep step in _steps) {
      _label = step.label;
      notifyListeners();
      try {
        await step.run(this);
      } catch (error, stack) {
        assert(() { debugPrint('Boot step "${step.label}" failed: $error\n$stack'); return true; }());
        if (step.label == 'Reading your ledger') _error = error;
      }
      done += step.weight;
      _progress = done / total;
      notifyListeners();
    }

    _label = 'Ready';
    _finished = true;
    notifyListeners();
  }

  Future<void> _precacheSplash() async {
    await _warm(<String>[
      'assets/Vertical_Loading_Screen.webp',
      'assets/Horizontal_Loading_Screen.webp',
    ]);
  }

  Future<void> _precacheGame() async {
    await _warm(Art.preload);
  }

  Future<void> _warm(List<String> assets) async {
    for (final String asset in assets) {
      if (!_context.mounted) return;
      try {
        await precacheImage(AssetImage(asset), _context);
      } catch (error) {
        assert(() { debugPrint('Could not precache $asset: $error'); return true; }());
      }
    }
  }
}
