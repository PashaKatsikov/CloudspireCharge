import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/art.dart';
import '../../core/charge_beacon.dart';
import '../../core/dawn_herald.dart';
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
  BootController(this._context);

  final BuildContext _context;

  double _progress = 0;
  String _label = 'Summoning the sky';
  bool _finished = false;
  Object? _error;

  Storage? storage;
  AppState? appState;

  double get progress => _progress;
  String get label => _label;
  bool get finished => _finished;
  Object? get error => _error;

  late final List<_BootStep> _steps = <_BootStep>[
    _BootStep('Summoning the sky', 1, (BootController c) async {
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }),
    _BootStep('Opening the archives', 3, (BootController c) async {
      c.storage = await Storage.open();
    }),
    _BootStep('Painting Olympus', 3, (BootController c) async {
      await c._precache();
    }),
    _BootStep('Reading your ledger', 2, (BootController c) async {
      PortraitStore? portraits;
      try {
        portraits = await PortraitStore.open();
      } catch (error, stack) {
        debugPrint('Portrait store skipped: $error\n$stack');
      }
      final AppState state = AppState(c.storage!, portraits: portraits);
      c.appState = state;
      await state.flush();
    }),
    _BootStep('Charging the bolts', 1, (BootController c) async {
      // The splash stays orientation-free; the game locks to portrait only when
      // the shell takes over, so a landscape device still gets a full splash.
      await SchedulerBinding.instance.endOfFrame;
      unawaited(ChargeBeacon.instance.awaken());
      final AppState? state = c.appState;
      if (state != null) {
        unawaited(DawnHerald.instance.bind(state.settings));
      }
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
        debugPrint('Boot step "${step.label}" failed: $error\n$stack');
        // A failing optional service must never block the launch.
        if (step.label == 'Opening the archives') _error = error;
      }
      done += step.weight;
      _progress = done / total;
      notifyListeners();
    }

    _label = 'Ready';
    _finished = true;
    notifyListeners();
  }

  Future<void> _precache() async {
    const List<String> assets = <String>[
      'assets/Vertical_Loading_Screen.webp',
      'assets/Horizontal_Loading_Screen.webp',
      ...Art.preload,
    ];
    for (final String asset in assets) {
      if (!_context.mounted) return;
      try {
        await precacheImage(AssetImage(asset), _context);
      } catch (error) {
        debugPrint('Could not precache $asset: $error');
      }
    }
  }
}
