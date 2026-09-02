import 'dart:async';
import 'dart:io';

import 'spire_orbit.dart';
import 'veil/aether_models.dart';
import 'veil/nimbus_link.dart';
import 'veil/spire_trace.dart';
import 'currents/aether_post.dart';
import 'keep/bolt_relay.dart';
import 'currents/nimbus_probe.dart';
import 'currents/origin_beacon.dart';
import 'currents/sky_agent.dart';
import 'keep/spire_vault.dart';
import 'keep/tap_bridge.dart';

class AetherRouter {
  AetherRouter({
    required this.vault,
    required this.probe,
    required this.attribution,
    required this.exchange,
    required this.notifications,
    required this.agent,
    required this.runtimeEnabled,
  });

  final SpireVault vault;
  final NimbusProbe probe;
  final OriginBeacon attribution;
  final AetherPost exchange;
  final BoltRelay notifications;
  final SkyAgent agent;
  final bool runtimeEnabled;

  bool get enabled => runtimeEnabled && SpireOrbit.grayCredentialsReady;

  Future<OrbitDestination>? _decideFuture;

  Future<OrbitDestination> decide({
    required void Function(double value) onProgress,
  }) => _decideFuture ??= _decide(
    onProgress: onProgress,
  ).whenComplete(() => _decideFuture = null);

  Future<OrbitDestination> _decide({
    required void Function(double value) onProgress,
  }) async {
    if (!enabled) {
      spireTrace(
        () =>
            '[SPIRE.ROUTE] gate disabled '
            'runtime=$runtimeEnabled creds=${SpireOrbit.grayCredentialsReady}',
      );
      onProgress(1);
      return const SanctumNest();
    }

    spireTrace(() => '[SPIRE.ROUTE] decide start route=${vault.route}');

    notifications.onTokenChanged = _refreshForToken;

    // INVARIANT: the launch tap is taken before push bootstrap, the
    // reachability probe and attribution. Every one of those can stall for
    // seconds, and a tapped destination that loses that race leaves the user on
    // the config URL instead of the link they actually tapped.
    final String? launchTap = await TapBridge.consume();
    if (launchTap != null) {
      spireTrace(() => '[SPIRE.ROUTE] launch tap → $launchTap');
      await vault.saveRoute(NimbusLane.aether);
      notifications.noteLaunchTapConsumed();
      // Anything parked by an earlier tap is stale next to the one that just
      // opened the app.
      await vault.takeQueuedUrl();
      unawaited(_backgroundDispatch());
      onProgress(1);
      return AetherNest(launchTap, coldLaunch: true);
    }

    onProgress(0.12);
    return switch (vault.route) {
      NimbusLane.pending => _firstDecision(onProgress),
      NimbusLane.aether => _returningAether(onProgress),
      NimbusLane.sanctum => _returningSanctum(onProgress),
    };
  }

  Future<OrbitDestination> _firstDecision(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      spireTrace(() => '[SPIRE.ROUTE] first: no interface → offline');
      return const SignalGapNest(returnToSanctum: false);
    }
    progress(0.28);
    if (!await probe.canReachNetwork()) {
      spireTrace(() => '[SPIRE.ROUTE] first: DNS probe failed → offline');
      return const SignalGapNest(returnToSanctum: false);
    }
    progress(0.48);
    await attribution.askTrackingConsent();
    await attribution.awaitSignals();
    progress(0.72);
    final OrbitReply reply = await _requestConfig();
    progress(1);
    spireTrace(
      () =>
          '[SPIRE.ROUTE] first: config hasDest=${reply.hasDestination} '
          'url=${reply.url}',
    );
    if (reply.hasDestination) {
      await vault.saveRoute(NimbusLane.aether);
      return AetherNest(reply.url!);
    }
    if (reply.isTransientFailure) {
      return const SignalGapNest(returnToSanctum: false);
    }
    await vault.saveRoute(NimbusLane.sanctum);
    return const SanctumNest();
  }

  Future<OrbitDestination> _returningAether(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      return const SignalGapNest(returnToSanctum: false);
    }
    // A tap parked while no surface could show it still outranks the cache and
    // the config — it is the newest thing the user asked for.
    final String? queued = await vault.takeQueuedUrl();
    if (queued != null) {
      spireTrace(() => '[SPIRE.ROUTE] queued tap → $queued');
      progress(1);
      return AetherNest(queued);
    }
    // Vetted on the way out too: a cache written by an older build predates the
    // check that now happens when a config reply is parsed.
    final String? cached = NimbusLink.normalize(await vault.savedUrl());
    if (cached != null && !vault.cachedUrlExpired) {
      progress(1);
      return AetherNest(cached);
    }

    if (!await probe.canReachNetwork()) {
      return const SignalGapNest(returnToSanctum: false);
    }
    progress(0.62);
    await Future.wait<void>(<Future<void>>[
      notifications.arm(),
      attribution.start(),
    ]);
    await attribution.awaitSignals(
      installTimeout: const Duration(milliseconds: 8200),
    );
    final OrbitReply reply = await _requestConfig();
    progress(1);
    if (reply.hasDestination) return AetherNest(reply.url!);
    if (cached != null) return AetherNest(cached);
    return const SignalGapNest(returnToSanctum: false);
  }

  Future<OrbitDestination> _returningSanctum(
    void Function(double) progress,
  ) async {
    if (!await probe.hasInterface()) {
      progress(1);
      return const SanctumNest();
    }
    if (!await probe.canReachNetwork()) {
      progress(1);
      return const SanctumNest();
    }
    progress(0.55);
    await attribution.awaitSignals();
    final OrbitReply reply = await _requestConfig();
    progress(1);
    if (!reply.hasDestination) return const SanctumNest();
    await vault.saveRoute(NimbusLane.aether);
    return AetherNest(reply.url!);
  }

  Future<OrbitReply> _requestConfig({String? token}) async {
    final Map<String, dynamic> body = await attribution.compose(
      locale: Platform.localeName.replaceAll('-', '_'),
      pushToken: token ?? notifications.token,
    );
    return exchange.request(body);
  }

  Future<void> _backgroundDispatch() async {
    try {
      await Future.wait<void>(<Future<void>>[
        notifications.arm(),
        attribution.awaitSignals(),
      ]);
      await _requestConfig();
    } catch (_) {}
  }

  Future<void> _refreshForToken(String token) async {
    try {
      await _requestConfig(token: token);
    } catch (_) {}
  }

  Future<void> armRemoteSignals() => notifications.arm();

  Future<void> notePushToken(String token) => _refreshForToken(token);
}
