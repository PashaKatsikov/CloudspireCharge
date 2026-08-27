import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// One-shot reader for the URL SceneDelegate stashes on a cold-start tap.
///
/// The platform key value is `flutter.spire_tap_route` (SharedPreferences
/// prefix + [_iosSlot]). That string is load-bearing for already-installed
/// builds and must not change.
abstract final class TapBridge {
  static const String _iosSlot = 'spire_tap_route';

  static Future<String?> consume() {
    return switch (Platform.operatingSystem) {
      'ios' => _drainIosSlot(),
      _ => Future<String?>.value(null),
    };
  }

  static Future<String?> _drainIosSlot() async {
    try {
      final SharedPreferences box = await SharedPreferences.getInstance();
      final String? captured = _nonBlank(box.getString(_iosSlot));
      if (captured == null) return null;
      await box.remove(_iosSlot);
      return captured;
    } on Object {
      return null;
    }
  }

  static String? _nonBlank(String? raw) {
    if (raw == null) return null;
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
