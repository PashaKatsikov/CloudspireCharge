/// External pages opened in the in-app browser.
///
/// These are the only network requests the app can ever make; every gameplay
/// feature works with no connection at all.
abstract final class Links {
  static const String privacyPolicy =
      'https://cloudspirecharge.com/privacy-policy.html';
  static const String support = 'https://cloudspirecharge.com/support.html';
  static const String supportEmail = 'support@cloudspirecharge.com';
}
