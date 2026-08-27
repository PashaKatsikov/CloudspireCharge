import 'package:cloudspire_charge/aether/spire_orbit.dart';
import 'package:cloudspire_charge/aether/currents/sky_agent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encoded orbit credentials round-trip', () {
    expect(SpireOrbit.endpoint, 'https://cloudspirecharge.com/config.php');
    expect(SpireOrbit.gcdBase, 'https://gcdsdk.appsflyer.com/install_data/v5.0/');
    expect(SpireOrbit.webKitVersion, '605.1.15');
    expect(SpireOrbit.safariVersion, '18.7');
    expect(SpireOrbit.safariTail, '604.1');
    expect(SpireOrbit.appsFlyerKey, 'fLpSMSUf4CPowPeKXtLB8M');
    expect(SpireOrbit.firebaseProjectNumber, '553282410823');
    expect(SpireOrbit.uaProduct, 'Mozilla/5.0');
    expect(SpireOrbit.uaPlatformPrefix, '(iPhone; CPU iPhone OS');
    expect(SpireOrbit.uaPlatformSuffix, 'like Mac OS X)');
    expect(SpireOrbit.uaEngine, 'AppleWebKit/605.1.15 (KHTML, like Gecko)');
    expect(SpireOrbit.uaMobileToken, 'Mobile/15E148');
    expect(SpireOrbit.uaAppIdToken, 'appid/');
    expect(SpireOrbit.uaAppNameToken, 'appname/');
    expect(SpireOrbit.appNameToken, 'CloudspireCharge');
    expect(SpireOrbit.grayCredentialsReady, isTrue);
    expect(SpireOrbit.bundleId, 'com.cloudspire.chargegame');
    expect(SpireOrbit.iosStoreId, '6797953866');
  });

  test('encoded 1.0.3 vault keys round-trip to the exact legacy strings', () {
    expect(SpireOrbit.legacyLaneKey, 'spire.gate.route');
    expect(SpireOrbit.legacyHorizonKey, 'spire.gate.expiry');
    expect(SpireOrbit.legacyLullKey, 'spire.gate.invite.after');
    expect(SpireOrbit.legacyBoltOkKey, 'spire.gate.push.allowed');
    expect(SpireOrbit.legacyBoltHushKey, 'spire.gate.push.os_denied');
    expect(SpireOrbit.legacyCacheUrlKey, 'spire.gate.secure.destination');
    expect(SpireOrbit.legacyStashUrlKey, 'spire.gate.secure.pending');
  });

  test('fallback user agent carries encoded identity suffix', () {
    final String ua = SkyAgent().userAgent;
    expect(ua, startsWith('Mozilla/5.0'));
    expect(ua, contains('appid/6797953866'));
    expect(ua, contains('appname/CloudspireCharge'));
    expect(ua, isNot(contains('Dart')));
    expect(ua, isNot(contains('Flutter')));
  });
}
