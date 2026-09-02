import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../spire_orbit.dart';
import '../veil/spire_trace.dart';
import 'spire_vault.dart';

@pragma('vm:entry-point')
Future<void> spireBackgroundPulse(RemoteMessage _) async {}

/// FCM / APNs hub. Armed only after the aether (gray) destination is chosen.
/// Sanctum (white) users never initialize Firebase through this class.
class BoltRelay {
  BoltRelay(this._vault);

  final SpireVault _vault;
  FirebaseMessaging? _messaging;
  Future<void>? _armFuture;
  Future<void>? _bootFuture;
  Future<bool>? _permissionFuture;
  String? _token;
  bool _armed = false;
  bool _launchTapConsumed = false;

  void Function(String token)? onTokenChanged;

  /// Set by the portal while it is on screen. A tap that arrives with this in
  /// place navigates immediately; without it the destination goes to the vault
  /// for whichever surface opens next.
  void Function(String url)? onDestination;

  String? get token => _token;
  bool get isArmed => _armed;

  /// Told by the router that this launch already opened on the tap held in the
  /// native slot, so Firebase's replay of that same notification is ignored.
  void noteLaunchTapConsumed() => _launchTapConsumed = true;

  Future<void> arm() => _armFuture ??= _arm();

  Future<void> _arm() async {
    if (!SpireOrbit.grayCredentialsReady) return;
    try {
      await Firebase.initializeApp();
      try {
        await FirebaseAppCheck.instance.activate(
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      } catch (error) {
        spireTrace(() => '[SPIRE.BOLT] AppCheck skipped: $error');
      }
      _armed = true;
      await boot();
    } catch (error) {
      spireTrace(() => '[SPIRE.BOLT] arm failed: $error');
    }
  }

  Future<void> boot() => _bootFuture ??= _boot();

  Future<void> _boot() async {
    if (!_armed) return;
    final FirebaseMessaging messaging = FirebaseMessaging.instance;
    _messaging = messaging;

    // Subscribed before the first await so a tap that lands while the initial
    // message is still being fetched is not dropped on the floor.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // Firebase replays the notification that opened the app here as well. When
    // the native slot already handed it over, asking again would only queue the
    // very same navigation a second time.
    if (!_launchTapConsumed) {
      final RemoteMessage? initial = await messaging.getInitialMessage().timeout(
        const Duration(milliseconds: 4700),
        onTimeout: () => null,
      );
      final String? launch = initial == null ? null : _extract(initial.data);
      if (launch != null) await _vault.queueUrl(launch);
    }

    FirebaseMessaging.onBackgroundMessage(spireBackgroundPulse);
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    messaging.onTokenRefresh.listen((String value) {
      _token = value;
      onTokenChanged?.call(value);
    });
    await _waitForApns();
    _token = await messaging.getToken();
  }

  /// A tap either goes straight into a portal that is already on screen, or
  /// waits in the vault for the surface that opens next.
  void _handleTap(RemoteMessage message) {
    final String? url = _extract(message.data);
    if (url == null) return;
    final void Function(String url)? live = onDestination;
    if (live == null) {
      spireTrace(() => '[SPIRE.BOLT] tap queued $url');
      unawaited(_vault.queueUrl(url));
      return;
    }
    spireTrace(() => '[SPIRE.BOLT] tap live $url');
    live(url);
  }

  String? _extract(Map<String, dynamic> payload) {
    for (final String key in const <String>[
      'deep_link',
      'target',
      'url',
      'deeplink',
      'link',
    ]) {
      final Object? value = payload[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    for (final String container in const <String>['payload', 'data']) {
      final Object? nested = payload[container];
      if (nested is Map) {
        final String? found = _extract(Map<String, dynamic>.from(nested));
        if (found != null) return found;
      }
    }
    return null;
  }

  Future<void> _waitForApns({int attempts = 10}) async {
    final FirebaseMessaging? messaging = _messaging;
    if (messaging == null) return;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        if ((await messaging.getAPNSToken())?.isNotEmpty ?? false) return;
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 470));
    }
  }

  Future<bool> canOfferPermission() async {
    if (!_armed || _vault.pushDeniedByOs) return false;
    final FirebaseMessaging? messaging = _messaging;
    if (messaging == null) return false;
    final AuthorizationStatus status =
        (await messaging.getNotificationSettings()).authorizationStatus;
    if (status == AuthorizationStatus.denied) {
      await _vault.markPushDeniedByOs();
      return false;
    }
    return status == AuthorizationStatus.notDetermined ||
        status == AuthorizationStatus.provisional;
  }

  Future<bool> askPermission() {
    return _permissionFuture ??= _performPermissionRequest().whenComplete(
      () => _permissionFuture = null,
    );
  }

  Future<bool> _performPermissionRequest() async {
    if (!_armed || _messaging == null) return false;
    final NotificationSettings result = await _messaging!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final bool accepted =
        result.authorizationStatus == AuthorizationStatus.authorized ||
        result.authorizationStatus == AuthorizationStatus.provisional;
    await _vault.setPushAllowed(accepted);
    if (!accepted && result.authorizationStatus == AuthorizationStatus.denied) {
      await _vault.markPushDeniedByOs();
    }
    if (accepted) {
      await _waitForApns(attempts: 15);
      _token = await _messaging!.getToken();
      if (_token?.isNotEmpty ?? false) onTokenChanged?.call(_token!);
    }
    return accepted;
  }
}
