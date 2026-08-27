// ignore_for_file: avoid_print

// Dev-only sealer for unveilVolt payloads.
// Keep _voltSeed / _maskAt byte-identical to lib/aether/veil/volt_codec.dart.
// Invoke with: dart run tool/encode_spire_values.dart
// then paste the printed <int>[...] lists into SpireOrbit.

const List<int> _voltSeed = <int>[
  0x43,
  0x6C,
  0x64,
  0x53,
  0x70,
  0x72,
  0x2E,
  0x32,
  0x36,
  0x2E,
  0x4F,
  0x6C,
  0x79,
  0x7A,
  0x91,
  0xA3,
];

int _maskAt(int index) {
  final int seed = _voltSeed[index % _voltSeed.length];
  var hash = 0x811C9DC5;
  hash ^= seed;
  hash = (hash * 0x01000193) & 0xFFFFFFFF;
  hash ^= index;
  hash = (hash * 0x01000193) & 0xFFFFFFFF;
  return (hash ^ (hash >> 13) ^ (index * 29)) & 0xFF;
}

List<int> _seal(String plain) {
  final List<int> units = plain.codeUnits;
  return <int>[for (int i = 0; i < units.length; i++) units[i] ^ _maskAt(i)];
}

String _unseal(List<int> sealed) {
  return String.fromCharCodes(<int>[
    for (int i = 0; i < sealed.length; i++) sealed[i] ^ _maskAt(i),
  ]);
}

class _SealedLine {
  const _SealedLine(this.field, this.plain);

  final String field;
  final String plain;
}

void main() {
  const List<_SealedLine> lines = <_SealedLine>[
    _SealedLine('config', 'https://cloudspirecharge.com/config.php'),
    _SealedLine('gcd', 'https://gcdsdk.appsflyer.com/install_data/v5.0/'),
    _SealedLine('webkit', '605.1.15'),
    _SealedLine('safari', '18.7'),
    _SealedLine('safariTail', '604.1'),
    _SealedLine('appsFlyerDevKey', 'fLpSMSUf4CPowPeKXtLB8M'),
    _SealedLine('firebaseProjectNumber', '553282410823'),
    _SealedLine('uaProduct', 'Mozilla/5.0'),
    _SealedLine('uaPlatformPrefix', '(iPhone; CPU iPhone OS'),
    _SealedLine('uaPlatformSuffix', 'like Mac OS X)'),
    _SealedLine('uaEngine', 'AppleWebKit/605.1.15 (KHTML, like Gecko)'),
    _SealedLine('uaMobileToken', 'Mobile/15E148'),
    _SealedLine('uaAppIdToken', 'appid/'),
    _SealedLine('uaAppNameToken', 'appname/'),
    _SealedLine('appNameToken', 'CloudspireCharge'),
    _SealedLine('legacyLane', 'spire.gate.route'),
    _SealedLine('legacyHorizon', 'spire.gate.expiry'),
    _SealedLine('legacyLull', 'spire.gate.invite.after'),
    _SealedLine('legacyBoltOk', 'spire.gate.push.allowed'),
    _SealedLine('legacyBoltHush', 'spire.gate.push.os_denied'),
    _SealedLine('legacyCacheUrl', 'spire.gate.secure.destination'),
    _SealedLine('legacyStashUrl', 'spire.gate.secure.pending'),
  ];

  var mismatches = 0;
  for (final _SealedLine line in lines) {
    final List<int> sealed = _seal(line.plain);
    print(
      "  static const List<int> _${line.field} = <int>[${sealed.join(', ')}];",
    );
    if (_unseal(sealed) != line.plain) {
      print('  // MISMATCH ${line.field}');
      mismatches += 1;
    }
  }

  if (mismatches != 0) {
    throw StateError('SPIRE sealer: $mismatches payload(s) failed to unseal');
  }
  print('SPIRE sealer: ${lines.length} payloads sealed and unsealed');
}
