import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../spire_orbit.dart';

class SkyAgent extends http.BaseClient {
  final http.Client _transport = http.Client();
  String? _userAgent;

  Future<void> prepare() async {
    try {
      if (!Platform.isIOS) {
        _userAgent = _fallback();
        return;
      }
      final IosDeviceInfo info = await DeviceInfoPlugin().iosInfo;
      final String version = _normalizedIos(info.systemVersion);
      _userAgent = _mobileSafari(version);
    } catch (_) {
      _userAgent = _fallback();
    }
  }

  String get userAgent => _userAgent ?? _fallback();

  String _normalizedIos(String raw) {
    final List<int> components = raw
        .split('.')
        .map(int.tryParse)
        .whereType<int>()
        .take(3)
        .toList();
    if (components.isEmpty || components.first < 18) return '18.7';
    return components.join('.');
  }

  // GAME THEME CATEGORY: slot  (operator requested identity suffix on UA;
  // both identity tokens are encoded byte arrays, assembled at runtime)
  String _mobileSafari(String iosVersion) {
    final String cpu = iosVersion.replaceAll('.', '_');
    final String base =
        '${SpireOrbit.uaProduct} ${SpireOrbit.uaPlatformPrefix} $cpu '
        '${SpireOrbit.uaPlatformSuffix} ${SpireOrbit.uaEngine} '
        'Version/${SpireOrbit.safariVersion} ${SpireOrbit.uaMobileToken} '
        'Safari/${SpireOrbit.safariTail}';
    if (SpireOrbit.uaAppIdToken.isEmpty) return base;
    return '$base ${SpireOrbit.uaAppIdToken}${SpireOrbit.iosStoreId}'
        ' ${SpireOrbit.uaAppNameToken}${SpireOrbit.appNameToken}';
  }

  String _fallback() => _mobileSafari('18.7');

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => userAgent);
    return _transport.send(request);
  }

  @override
  void close() => _transport.close();
}
