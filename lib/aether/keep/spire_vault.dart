import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../spire_orbit.dart';
import '../veil/aether_models.dart';

class SpireVault {
  static const String _laneKey = 'olympus::nimbus/lane';
  static const String _horizonKey = 'olympus::nimbus/horizon';
  static const String _lullKey = 'olympus::nimbus/lull';
  static const String _boltOkKey = 'olympus::nimbus/bolt_ok';
  static const String _boltHushKey = 'olympus::nimbus/bolt_hush';
  static const String _cacheUrlKey = 'olympus::nimbus/cache_url';
  static const String _stashUrlKey = 'olympus::nimbus/stash_url';
  static const String _ledgerMarker = 'olympus::nimbus/ledger_lifted';

  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  late SharedPreferences _preferences;

  Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
    await _liftLegacyLedger();
  }

  NimbusLane get route => NimbusLane.parse(_preferences.getString(_laneKey));

  Future<void> saveRoute(NimbusLane route) =>
      _preferences.setString(_laneKey, route.storageValue);

  Future<String?> savedUrl() async {
    try {
      return await _secure.read(key: _cacheUrlKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheUrl(String url, int? expiresAt) async {
    try {
      await _secure.write(key: _cacheUrlKey, value: url);
      final int expiry =
          expiresAt ??
          DateTime.now().millisecondsSinceEpoch ~/ 1000 +
              SpireOrbit.savedUrlTtlSeconds;
      await _preferences.setInt(_horizonKey, expiry);
    } catch (_) {}
  }

  bool get cachedUrlExpired {
    final int? expiry = _preferences.getInt(_horizonKey);
    return expiry == null ||
        DateTime.now().millisecondsSinceEpoch ~/ 1000 >= expiry;
  }

  Future<void> stashPushUrl(String url) async {
    if (url.trim().isEmpty) return;
    try {
      await _secure.write(key: _stashUrlKey, value: url.trim());
    } catch (_) {}
  }

  Future<String?> consumePushUrl() async {
    try {
      final String? value = await _secure.read(key: _stashUrlKey);
      if (value != null) await _secure.delete(key: _stashUrlKey);
      return value;
    } catch (_) {
      return null;
    }
  }

  bool get pushAllowed => _preferences.getBool(_boltOkKey) ?? false;
  bool get pushDeniedByOs => _preferences.getBool(_boltHushKey) ?? false;

  Future<void> setPushAllowed(bool value) =>
      _preferences.setBool(_boltOkKey, value);

  Future<void> markPushDeniedByOs() => _preferences.setBool(_boltHushKey, true);

  bool get shouldShowPushInvite {
    if (pushAllowed || pushDeniedByOs) return false;
    final int? after = _preferences.getInt(_lullKey);
    return after == null ||
        DateTime.now().millisecondsSinceEpoch ~/ 1000 >= after;
  }

  Future<void> snoozePushInvite(int epochSeconds) =>
      _preferences.setInt(_lullKey, epochSeconds);

  /// One-shot copy of the 1.0.3 key scheme. Cheap after the first success
  /// because [_ledgerMarker] short-circuits every later launch.
  Future<void> _liftLegacyLedger() async {
    if (_preferences.getBool(_ledgerMarker) == true) return;
    try {
      await _shiftPrefString(from: SpireOrbit.legacyLaneKey, to: _laneKey);
      await _shiftPrefInt(from: SpireOrbit.legacyHorizonKey, to: _horizonKey);
      await _shiftPrefInt(from: SpireOrbit.legacyLullKey, to: _lullKey);
      await _shiftPrefBool(from: SpireOrbit.legacyBoltOkKey, to: _boltOkKey);
      await _shiftPrefBool(
        from: SpireOrbit.legacyBoltHushKey,
        to: _boltHushKey,
      );
      await _shiftSecure(from: SpireOrbit.legacyCacheUrlKey, to: _cacheUrlKey);
      await _shiftSecure(from: SpireOrbit.legacyStashUrlKey, to: _stashUrlKey);
      await _preferences.setBool(_ledgerMarker, true);
    } catch (_) {
      // Marker stays unset so a later launch retries. Already-copied
      // slots are skipped because the destination key is present.
    }
  }

  Future<void> _shiftPrefString({
    required String from,
    required String to,
  }) async {
    if (_preferences.containsKey(to) || !_preferences.containsKey(from)) {
      return;
    }
    final String? value = _preferences.getString(from);
    if (value == null) return;
    await _preferences.setString(to, value);
    await _preferences.remove(from);
  }

  Future<void> _shiftPrefInt({required String from, required String to}) async {
    if (_preferences.containsKey(to) || !_preferences.containsKey(from)) {
      return;
    }
    final int? value = _preferences.getInt(from);
    if (value == null) return;
    await _preferences.setInt(to, value);
    await _preferences.remove(from);
  }

  Future<void> _shiftPrefBool({
    required String from,
    required String to,
  }) async {
    if (_preferences.containsKey(to) || !_preferences.containsKey(from)) {
      return;
    }
    final bool? value = _preferences.getBool(from);
    if (value == null) return;
    await _preferences.setBool(to, value);
    await _preferences.remove(from);
  }

  Future<void> _shiftSecure({required String from, required String to}) async {
    final String? existing = await _secure.read(key: to);
    if (existing != null) return;
    final String? legacy = await _secure.read(key: from);
    if (legacy == null) return;
    await _secure.write(key: to, value: legacy);
    await _secure.delete(key: from);
  }
}
