import 'package:flutter/foundation.dart';

void spireTrace(String Function() message) {
  assert(() { debugPrint(message()); return true; }());
}
