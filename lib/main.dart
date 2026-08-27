import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'aether/aether_router.dart';
import 'aether/spire_orbit.dart';
import 'aether/veil/spire_trace.dart';
import 'aether/currents/aether_post.dart';
import 'aether/keep/bolt_relay.dart';
import 'aether/currents/nimbus_probe.dart';
import 'aether/currents/origin_beacon.dart';
import 'aether/currents/sky_agent.dart';
import 'aether/keep/spire_vault.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SpireVault vault = SpireVault();
  final SkyAgent agent = SkyAgent();
  await Future.wait<void>(<Future<void>>[vault.initialize(), agent.prepare()]);

  spireTrace(
    () =>
        '[SPIRE.BOOT] credentialsReady=${SpireOrbit.grayCredentialsReady} '
        'endpoint=${SpireOrbit.endpoint} '
        'afKeyLen=${SpireOrbit.appsFlyerKey.length} '
        'fbNum=${SpireOrbit.firebaseProjectNumber}',
  );

  final NimbusProbe probe = NimbusProbe();
  final BoltRelay notifications = BoltRelay(vault);
  final OriginBeacon attribution = OriginBeacon(agent);
  final AetherRouter router = AetherRouter(
    vault: vault,
    probe: probe,
    attribution: attribution,
    exchange: AetherPost(agent, vault),
    notifications: notifications,
    agent: agent,
    runtimeEnabled: SpireOrbit.grayCredentialsReady,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFEAF5FE),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(CloudspireApp(router: router));
}
