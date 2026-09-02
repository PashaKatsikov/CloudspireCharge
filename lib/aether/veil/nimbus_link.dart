/// Gatekeeper for every URL that reaches the in-app WebView.
///
/// A notification payload is untrusted input: it can hold a `javascript:`
/// string, an app scheme that would hand the session to another app, a bare
/// path, or plain noise. Only an absolute http/https URL carrying a host gets
/// through, so a malformed or hostile push can never become a navigation.
///
/// Every entry point — the native launch slot, Firebase's initial message, a
/// live tap, the config reply, the cache — passes through here, which is what
/// makes "the link that opens is the link that was sent" hold everywhere.
abstract final class NimbusLink {
  /// Returns the URL to load, or null when the value is not openable.
  ///
  /// `http` is kept as `http`: the destination has to be the one that was sent,
  /// and silently upgrading the scheme would change it. A bare `host/path` is
  /// promoted to https instead of rejected, because payloads carry both forms.
  static String? normalize(String? raw) {
    final String trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final Uri? parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;
    if (parsed.hasScheme) {
      final bool web = parsed.scheme == 'http' || parsed.scheme == 'https';
      // `host.isNotEmpty` rather than `hasAuthority`: `https:///path` parses
      // with an authority that is present but empty, and loading it goes
      // nowhere.
      return web && parsed.host.isNotEmpty ? trimmed : null;
    }
    final Uri? promoted = Uri.tryParse('https://$trimmed');
    if (promoted == null || promoted.host.isEmpty) return null;
    return promoted.toString();
  }
}
