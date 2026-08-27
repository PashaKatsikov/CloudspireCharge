import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

class NimbusProbe {
  final Connectivity _connectivity = Connectivity();

  Future<bool> hasInterface() async {
    try {
      final List<ConnectivityResult> status = await _connectivity
          .checkConnectivity();
      return status.any(
        (ConnectivityResult value) => value != ConnectivityResult.none,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> canReachNetwork() async {
    if (!await hasInterface()) return false;
    for (final String host in const <String>[
      'www.google.com',
      'captive.apple.com',
    ]) {
      try {
        final List<InternetAddress> records = await InternetAddress.lookup(
          host,
        ).timeout(const Duration(milliseconds: 5400));
        if (records.any(
          (InternetAddress record) => record.rawAddress.isNotEmpty,
        )) {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;
}
