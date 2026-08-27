/// Position-keyed XOR. Intentionally not a stream-cipher KSA/PRGA loop —
/// Apple clusters that graph across sibling binaries.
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

String unveilVolt(List<int> encoded) {
  if (encoded.isEmpty) return '';
  return String.fromCharCodes(
    List<int>.generate(
      encoded.length,
      (int index) => encoded[index] ^ _maskAt(index),
    ),
  );
}
