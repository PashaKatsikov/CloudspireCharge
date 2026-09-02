import Flutter
import UIKit
import UserNotifications

/// The slot a launch destination waits in until Dart can read it.
///
/// Written from exactly one place — a scene connecting *because* a notification
/// was tapped — which is what makes a value found here trustworthy: it can only
/// belong to the launch that is starting right now. A tap on a running app never
/// touches this slot; that path goes through Firebase to a live Dart handler.
///
/// The `flutter.` prefix is what lets `SharedPreferences` read the key on the
/// Dart side, and the name is load-bearing for installed builds.
enum NimbusTapSlot {
  static let routeKey = "flutter.spire_tap_route"

  private static let candidates = ["deep_link", "target", "url", "deeplink", "link"]

  /// Parks the destination carried by a tapped notification. Does nothing when
  /// the payload holds no web link — which is how a local dawn reminder stays
  /// out of the aether layer entirely.
  static func park(_ payload: [AnyHashable: Any]) {
    guard let url = destination(inside: payload) else { return }
    let defaults = UserDefaults.standard
    defaults.set(url, forKey: routeKey)
    defaults.synchronize()

    #if DEBUG
    NSLog("[SPIRE.TAP] parked launch destination") // #if DEBUG
    #endif
  }

  /// Pulls the first usable web link out of the payload, checking the flat keys
  /// before the containers a provider may nest them in. Non-web schemes are
  /// refused here as well as on the Dart side.
  private static func destination(inside payload: [AnyHashable: Any]) -> String? {
    if let direct = webLink(in: payload) { return direct }

    for container in ["payload", "data"] {
      guard let nested = payload[container] as? [AnyHashable: Any] else { continue }
      if let found = webLink(in: nested) { return found }
    }
    return nil
  }

  private static func webLink(in fields: [AnyHashable: Any]) -> String? {
    for candidate in candidates {
      guard let raw = fields[candidate] as? String else { continue }
      let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      guard
        let parsed = URL(string: trimmed),
        let scheme = parsed.scheme?.lowercased(),
        scheme == "https" || scheme == "http",
        parsed.host?.isEmpty == false
      else { continue }
      return trimmed
    }
    return nil
  }
}

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    // Parked ahead of `super`, which is what brings the Flutter engine up, so
    // the slot is in place before Dart reads its preferences.
    if let response = connectionOptions.notificationResponse {
      NimbusTapSlot.park(response.notification.request.content.userInfo)
    }

    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }
}
