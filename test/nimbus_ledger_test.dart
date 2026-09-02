import 'package:cloudspire_charge/aether/veil/aether_models.dart';
import 'package:cloudspire_charge/aether/keep/spire_vault.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('NimbusLane storage values stay the 1.0.3 wire strings', () {
    expect(NimbusLane.sanctum.storageValue, 'sanctum');
    expect(NimbusLane.aether.storageValue, 'aether');
    expect(NimbusLane.pending.storageValue, 'pending');
  });

  test('NimbusLane.parse reads only the written wire strings', () {
    expect(NimbusLane.parse('aether'), NimbusLane.aether);
    expect(NimbusLane.parse('sanctum'), NimbusLane.sanctum);
    expect(NimbusLane.parse('pending'), NimbusLane.pending);
    expect(NimbusLane.parse(null), NimbusLane.pending);
    expect(NimbusLane.parse(''), NimbusLane.pending);
    expect(NimbusLane.parse('portal'), NimbusLane.pending);
    expect(NimbusLane.parse('web'), NimbusLane.pending);
    expect(NimbusLane.parse('native'), NimbusLane.pending);
    expect(NimbusLane.parse('game'), NimbusLane.pending);
  });

  test('SpireVault lifts the 1.0.3 ledger once and then no-ops', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'spire.gate.route': 'aether',
      'spire.gate.expiry': 1999999999,
      'spire.gate.invite.after': 1888888888,
      'spire.gate.push.allowed': true,
      'spire.gate.push.os_denied': false,
    });
    FlutterSecureStorage.setMockInitialValues(<String, String>{
      'spire.gate.secure.destination': 'https://example.test/offer',
      'spire.gate.secure.pending': 'https://example.test/push',
    });

    final SpireVault vault = SpireVault();
    await vault.initialize();

    expect(vault.route, NimbusLane.aether);
    expect(vault.cachedUrlExpired, isFalse);
    expect(vault.pushAllowed, isTrue);
    expect(vault.pushDeniedByOs, isFalse);
    expect(vault.shouldShowPushInvite, isFalse);
    expect(await vault.savedUrl(), 'https://example.test/offer');

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('spire.gate.route'), isFalse);
    expect(prefs.containsKey('spire.gate.expiry'), isFalse);
    expect(prefs.containsKey('spire.gate.invite.after'), isFalse);
    expect(prefs.containsKey('spire.gate.push.allowed'), isFalse);
    expect(prefs.containsKey('spire.gate.push.os_denied'), isFalse);
    expect(prefs.getString('olympus::nimbus/lane'), 'aether');
    expect(prefs.getInt('olympus::nimbus/horizon'), 1999999999);
    expect(prefs.getInt('olympus::nimbus/lull'), 1888888888);
    expect(prefs.getBool('olympus::nimbus/bolt_ok'), isTrue);
    expect(prefs.getBool('olympus::nimbus/bolt_hush'), isFalse);
    expect(prefs.getBool('olympus::nimbus/ledger_lifted'), isTrue);

    const FlutterSecureStorage secure = FlutterSecureStorage();
    expect(await secure.read(key: 'spire.gate.secure.destination'), isNull);
    expect(
      await secure.read(key: 'olympus::nimbus/cache_url'),
      'https://example.test/offer',
    );

    // A tapped URL parked by 1.0.3 must not survive into this launch, or it
    // would open instead of the URL the config returns.
    expect(prefs.getBool('olympus::nimbus/stash_retired'), isTrue);
    expect(await secure.read(key: 'spire.gate.secure.pending'), isNull);
    expect(await secure.read(key: 'olympus::nimbus/stash_url'), isNull);

    await vault.initialize();
    expect(vault.route, NimbusLane.aether);
    expect(prefs.getBool('olympus::nimbus/ledger_lifted'), isTrue);
  });

  test('SpireVault lifts a sanctum user with OS-denied push intact', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'spire.gate.route': 'sanctum',
      'spire.gate.push.os_denied': true,
    });
    FlutterSecureStorage.setMockInitialValues(<String, String>{});

    final SpireVault vault = SpireVault();
    await vault.initialize();

    expect(vault.route, NimbusLane.sanctum);
    expect(vault.pushAllowed, isFalse);
    expect(vault.pushDeniedByOs, isTrue);
    expect(vault.shouldShowPushInvite, isFalse);
    expect(await vault.savedUrl(), isNull);
  });

  test('SpireVault leaves a fresh install on the pending lane', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});

    final SpireVault vault = SpireVault();
    await vault.initialize();

    expect(vault.route, NimbusLane.pending);
    expect(vault.pushAllowed, isFalse);
    expect(vault.pushDeniedByOs, isFalse);
    expect(await vault.savedUrl(), isNull);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('olympus::nimbus/ledger_lifted'), isTrue);
    expect(prefs.containsKey('spire.gate.route'), isFalse);
  });
}
