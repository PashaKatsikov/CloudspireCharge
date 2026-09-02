import 'nimbus_link.dart';

enum NimbusLane {
  sanctum,
  aether,
  pending;

  String get storageValue => switch (this) {
    NimbusLane.sanctum => 'sanctum',
    NimbusLane.aether => 'aether',
    NimbusLane.pending => 'pending',
  };

  static NimbusLane parse(String? value) => switch (value) {
    'aether' => NimbusLane.aether,
    'sanctum' => NimbusLane.sanctum,
    _ => NimbusLane.pending,
  };
}

class OrbitReply {
  const OrbitReply({
    required this.accepted,
    this.url,
    this.expiresAt,
    this.reason,
  });

  factory OrbitReply.fromJson(Map<String, dynamic> json) {
    final Object? rawExpiry = json['expires'];
    final Object? rawUrl = json['url'];
    return OrbitReply(
      accepted: json['ok'] == true,
      // Vetted here so a destination that no in-app WebView could open reads as
      // no destination at all, rather than as a blank portal. It is also the
      // form that gets cached, which keeps the cache and the config in step.
      url: rawUrl is String ? NimbusLink.normalize(rawUrl) : null,
      expiresAt: rawExpiry is num
          ? rawExpiry.toInt()
          : int.tryParse(rawExpiry?.toString() ?? ''),
      reason: json['message']?.toString(),
    );
  }

  factory OrbitReply.rejected(String reason) =>
      OrbitReply(accepted: false, reason: reason);

  final bool accepted;
  final String? url;
  final int? expiresAt;
  final String? reason;

  bool get hasDestination => accepted && (url?.isNotEmpty ?? false);

  /// Timeouts and 5xx. A 404 / ok:false is a real organic "no offer", not a
  /// dead network — that must open the white game, not the offline screen.
  bool get isTransientFailure {
    final String? code = reason;
    if (code == 'network_failure' || code == 'invalid_response') return true;
    if (code == null) return false;
    return RegExp(r'^http_5\d\d$').hasMatch(code) ||
        code == 'http_408' ||
        code == 'http_429';
  }
}

sealed class OrbitDestination {
  const OrbitDestination();
}

final class SanctumNest extends OrbitDestination {
  const SanctumNest();
}

final class AetherNest extends OrbitDestination {
  const AetherNest(this.url, {this.coldLaunch = false});

  final String url;
  final bool coldLaunch;
}

final class SignalGapNest extends OrbitDestination {
  const SignalGapNest({required this.returnToSanctum});

  final bool returnToSanctum;
}
