import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../spire_orbit.dart';
import '../veil/spire_trace.dart';
import 'sky_agent.dart';

class OriginBeacon {
  OriginBeacon(this._agent);

  final SkyAgent _agent;
  AppsflyerSdk? _sdk;
  Map<String, dynamic>? _install;
  Map<String, dynamic>? _reopen;
  Map<String, dynamic>? _deepLink;
  Future<void>? _startFuture;
  Future<void>? _consentFuture;
  final Completer<void> _installReady = Completer<void>();
  final Completer<void> _deepLinkReady = Completer<void>();

  Future<void> start() => _startFuture ??= _start();

  /// ATT lives on its own future so a missed sheet (app not frontmost) can
  /// be retried on the next pipeline pass without re-initing the SDK.
  Future<void> askTrackingConsent() {
    final Future<void>? inFlight = _consentFuture;
    if (inFlight != null) return inFlight;
    final Future<void> started = _askTrackingConsent();
    _consentFuture = started;
    return started;
  }

  Future<void> _start() async {
    if (!SpireOrbit.grayCredentialsReady) {
      _completeEmpty();
      return;
    }
    try {
      await askTrackingConsent();
      final AppsflyerSdk sdk = AppsflyerSdk(
        AppsFlyerOptions(
          afDevKey: SpireOrbit.appsFlyerKey,
          appId: SpireOrbit.iosStoreId,
          showDebug: kDebugMode,
          timeToWaitForATTUserAuthorization: 9,
        ),
      );
      _sdk = sdk;
      sdk.onInstallConversionData(_acceptInstall);
      sdk.onAppOpenAttribution((dynamic raw) => _reopen = _flat(raw));
      sdk.onDeepLinking((DeepLinkResult result) {
        final Map<String, dynamic>? event = result.deepLink?.clickEvent;
        if (event != null) _deepLink = Map<String, dynamic>.from(event);
        if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
      });
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (error) {
      spireTrace(() => '[SPIRE.ORIGIN] initialization failed: $error');
      _completeEmpty();
    }
  }

  Future<void> _askTrackingConsent() async {
    if (!Platform.isIOS) return;
    try {
      TrackingStatus status =
          await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.notDetermined) return;
      await _waitUntilFrontmost();
      status = await AppTrackingTransparency.requestTrackingAuthorization();
      if (status == TrackingStatus.notDetermined) {
        await _waitUntilFrontmost();
        status = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      if (status == TrackingStatus.notDetermined) {
        _consentFuture = null;
      }
    } catch (_) {
      _consentFuture = null;
    }
  }

  Future<void> _waitUntilFrontmost() async {
    await WidgetsBinding.instance.endOfFrame;
    for (int attempt = 0; attempt < 21; attempt++) {
      final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) {
        await Future<void>.delayed(const Duration(milliseconds: 205));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 105));
    }
  }

  Future<void> _acceptInstall(dynamic raw) async {
    try {
      final Map<String, dynamic> received = _flat(raw);
      final String? status = received['status']?.toString().toLowerCase();
      final bool failed =
          status == 'failure' ||
          (received['af_status'] == null && received.containsKey('status'));
      spireTrace(
        () =>
            '[SPIRE.ORIGIN] conversion status=$status '
            'af_status=${received['af_status']} keys=${received.keys.toList()}',
      );
      if (failed) {
        _install = <String, dynamic>{};
      } else if (received['af_status'] == 'Organic') {
        await Future<void>.delayed(
          const Duration(seconds: SpireOrbit.organicRecheckSeconds),
        );
        final Map<String, dynamic>? gcd = await _fetchGcd();
        if (gcd == null) {
          _install = received;
        } else {
          _install = <String, dynamic>{...received, ...gcd};
          _install!.putIfAbsent('af_status', () => received['af_status']);
        }
      } else {
        _install = received;
      }
    } catch (error) {
      spireTrace(() => '[SPIRE.ORIGIN] conversion parse error: $error');
      _install = <String, dynamic>{};
    } finally {
      if (!_installReady.isCompleted) _installReady.complete();
    }
  }

  Map<String, dynamic> _flat(dynamic raw) {
    if (raw is! Map) return <String, dynamic>{};
    final Map<String, dynamic> map = Map<String, dynamic>.from(raw);
    final Object? payload = map['payload'];
    return payload is Map ? Map<String, dynamic>.from(payload) : map;
  }

  Future<Map<String, dynamic>?> _fetchGcd() async {
    final String? uid = await appsFlyerId();
    if (uid == null || uid.isEmpty) return null;
    try {
      // iOS GCD path uses the numeric store id, not the bundle id
      // (gray_flow_lessons.md §11).
      final String base = SpireOrbit.gcdBase.endsWith('/')
          ? SpireOrbit.gcdBase
          : '${SpireOrbit.gcdBase}/';
      final Uri uri = Uri.parse(
        '${base}id${SpireOrbit.iosStoreId}?device_id=$uid',
      );
      final response = await _agent
          .get(
            uri,
            headers: <String, String>{
              'Authorization': 'Bearer ${SpireOrbit.appsFlyerKey}',
            },
          )
          .timeout(const Duration(milliseconds: 15200));
      if (response.statusCode != 200) return null;
      final Object? decoded = jsonDecode(response.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> awaitSignals({
    Duration installTimeout = const Duration(milliseconds: 10500),
  }) async {
    await start();
    await Future.wait<void>(<Future<void>>[
      _installReady.future.timeout(installTimeout, onTimeout: () {}),
      _deepLinkReady.future.timeout(
        const Duration(milliseconds: 7300),
        onTimeout: () {},
      ),
    ]);
  }

  Future<String?> appsFlyerId() async {
    try {
      return await _sdk?.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> compose({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};
    if (_install != null) body.addAll(_install!);
    if (_reopen != null) {
      _reopen!.forEach(
        (String key, dynamic value) => body.putIfAbsent(key, () => value),
      );
    }
    if (_deepLink != null) {
      _deepLink!.forEach(
        (String key, dynamic value) => body.putIfAbsent(key, () => value),
      );
    }

    body['af_id'] = await appsFlyerId() ?? body['af_id'] ?? '';
    body['bundle_id'] = SpireOrbit.bundleId;
    body['os'] = 'iOS';
    body['store_id'] = SpireOrbit.storeToken;
    body['locale'] = locale;
    if (pushToken != null &&
        pushToken.isNotEmpty &&
        SpireOrbit.firebaseProjectNumber.isNotEmpty) {
      body['push_token'] = pushToken;
      body['firebase_project_id'] = SpireOrbit.firebaseProjectNumber;
    }

    if (Platform.isIOS) {
      try {
        if (await AppTrackingTransparency.trackingAuthorizationStatus ==
            TrackingStatus.authorized) {
          final String idfa =
              await AppTrackingTransparency.getAdvertisingIdentifier();
          if (idfa.isNotEmpty && !idfa.startsWith('00000000-')) {
            body['sub_id_10'] = idfa;
          }
        }
      } catch (_) {}
    }
    spireTrace(() => '[SPIRE.ORIGIN] payload ${jsonEncode(body)}');
    return body;
  }

  void _completeEmpty() {
    if (!_installReady.isCompleted) _installReady.complete();
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }
}
