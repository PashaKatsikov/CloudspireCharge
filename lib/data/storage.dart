import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_data.dart';

/// Local-only persistence. The app never talks to a server, so a single JSON
/// document in shared preferences is enough and keeps restores atomic.
class Storage {
  Storage(this._prefs);

  static const String _key = 'cloudspire_save_v1';

  final SharedPreferences _prefs;
  Timer? _debounce;

  static Future<Storage> open() async =>
      Storage(await SharedPreferences.getInstance());

  GameData load() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return GameData();
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return GameData.fromJson(decoded);
    } catch (error, stack) {
      assert(() { debugPrint('Corrupted save discarded: $error\n$stack'); return true; }());
    }
    return GameData();
  }

  /// Writes are coalesced: gameplay taps can fire many mutations per second.
  void scheduleSave(GameData data) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => save(data));
  }

  Future<void> save(GameData data) async {
    _debounce?.cancel();
    await _prefs.setString(_key, jsonEncode(data.toJson()));
  }

  Future<void> wipe() async {
    _debounce?.cancel();
    await _prefs.remove(_key);
  }
}
