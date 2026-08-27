import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Install origin as reported by AppsFlyer conversion data.
enum InstallOrigin { unknown, organic, nonOrganic }

/// Measures whether the player found the app themselves or through a campaign.
///
/// The origin is stored locally so the game can read it later; it is never
/// shown in the UI. Debug logs are stripped from release builds.
class ChargeBeacon {
  ChargeBeacon._();

  static final ChargeBeacon instance = ChargeBeacon._();

  static const String _devKey = 'fLpSMSUf4CPowPeKXtLB8M';
  static const String _appleAppId = '6797953866';
  static const String _originKey = 'cloudspire_install_origin';

  AppsflyerSdk? _sdk;
  InstallOrigin origin = InstallOrigin.unknown;
  bool _started = false;

  Future<void> awaken() async {
    if (_started) return;
    _started = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      origin = _decode(prefs.getString(_originKey));

      _sdk = AppsflyerSdk(
        AppsFlyerOptions(
          afDevKey: _devKey,
          appId: _appleAppId,
          showDebug: false,
          timeToWaitForATTUserAuthorization: 8.0,
        ),
      );
      _sdk!.onInstallConversionData((dynamic data) {
        _capture(data, prefs);
      });
      await _sdk!.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: false,
        registerOnDeepLinkingCallback: false,
      );
    } catch (error, stack) {
      _log(() => 'Beacon failed to start: $error\n$stack');
    }
  }

  /// iOS ATT prompt, delayed so the splash is already on screen.
  Future<void> askTracking() async {
    if (!Platform.isIOS) return;
    try {
      final TrackingStatus status =
          await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (error, stack) {
      _log(() => 'Tracking prompt skipped: $error\n$stack');
    }
  }

  void _capture(dynamic data, SharedPreferences prefs) {
    final Map<String, dynamic>? payload = _payloadOf(data);
    if (payload == null) return;
    final Object? status = payload['af_status'];
    if (status is! String || status.isEmpty) return;
    final InstallOrigin next = status.toLowerCase() == 'organic'
        ? InstallOrigin.organic
        : InstallOrigin.nonOrganic;
    origin = next;
    prefs.setString(_originKey, _encode(next));
    _log(() => 'Install origin stored: ${_encode(next)}');
  }

  static Map<String, dynamic>? _payloadOf(dynamic data) {
    if (data is! Map) return null;
    final Map<String, dynamic> map = Map<String, dynamic>.from(data);
    final Object? nested = map['payload'] ?? map['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    if (map.containsKey('af_status')) return map;
    return null;
  }

  static String _encode(InstallOrigin value) => switch (value) {
    InstallOrigin.organic => 'organic',
    InstallOrigin.nonOrganic => 'non-organic',
    InstallOrigin.unknown => 'unknown',
  };

  static InstallOrigin _decode(String? raw) => switch (raw) {
    'organic' => InstallOrigin.organic,
    'non-organic' => InstallOrigin.nonOrganic,
    _ => InstallOrigin.unknown,
  };

  static void _log(String Function() build) {
    assert(() {
      debugPrint(build());
      return true;
    }());
  }
}
