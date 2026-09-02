import 'package:cloudspire_charge/aether/veil/nimbus_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NimbusLink.normalize', () {
    test('keeps a web URL exactly as the payload sent it', () {
      expect(
        NimbusLink.normalize('https://example.test/offer?id=7#top'),
        'https://example.test/offer?id=7#top',
      );
    });

    test('keeps http as http instead of upgrading the scheme', () {
      // The destination has to be the one that was sent: a push carrying an
      // http link must open that link, not an https guess at it.
      expect(
        NimbusLink.normalize('  http://example.test/a  '),
        'http://example.test/a',
      );
    });

    test('promotes a bare host to https', () {
      expect(
        NimbusLink.normalize('example.test/offer'),
        'https://example.test/offer',
      );
    });

    test('keeps a URL whose path the WebView will have to escape itself', () {
      // Affiliate hops carry characters a stricter parser would reject. Vetting
      // must not be the reason such a link never opens.
      expect(
        NimbusLink.normalize('https://example.test/r?to=a|b'),
        'https://example.test/r?to=a|b',
      );
    });

    test('refuses anything the in-app WebView must not open', () {
      expect(NimbusLink.normalize(null), isNull);
      expect(NimbusLink.normalize(''), isNull);
      expect(NimbusLink.normalize('   '), isNull);
      expect(NimbusLink.normalize('javascript:alert(1)'), isNull);
      expect(NimbusLink.normalize('mailto:zeus@example.test'), isNull);
      expect(NimbusLink.normalize('cloudspire://offer'), isNull);
      expect(NimbusLink.normalize('https:///no-host'), isNull);
    });
  });
}
