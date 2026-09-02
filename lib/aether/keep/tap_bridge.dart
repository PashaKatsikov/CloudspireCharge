import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../veil/nimbus_link.dart';

/// Reads the destination `SceneDelegate.swift` parked in `UserDefaults` when the
/// app was launched by tapping a notification.
///
/// The slot is written only for a launch that a tap started, which is what keeps
/// it honest: nothing else can put a URL here, so whatever is found belongs to
/// the launch now starting.
///
/// The key must stay in step with `NimbusTapSlot.routeKey` on the native side,
/// which carries the `flutter.` prefix SharedPreferences adds on this side.
abstract final class TapBridge {
  static const String _routeSlot = 'spire_tap_route';

  /// One-shot: the slot is emptied as it is read, so a launch URL can never be
  /// replayed on a later start.
  static Future<String?> consume() async {
    if (!Platform.isIOS) return null;
    try {
      final SharedPreferences box = await SharedPreferences.getInstance();
      // The native write lands after the first `getInstance()` took its
      // snapshot, so the cached view has to be refreshed to see it.
      await box.reload();
      final String? parked = box.getString(_routeSlot);
      if (parked == null) return null;
      await box.remove(_routeSlot);
      return NimbusLink.normalize(parked);
    } catch (_) {
      return null;
    }
  }
}
