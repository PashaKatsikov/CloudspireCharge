import 'package:flutter/material.dart';

/// Colour language of Olympus: marble whites, sky blues, storm cyan and gold.
abstract final class Palette {
  static const Color skyTop = Color(0xFF4FA0EA);
  static const Color skyMid = Color(0xFF8FC8F5);
  static const Color skyLow = Color(0xFFCFE7FA);
  static const Color skyHaze = Color(0xFFEAF5FE);

  static const Color deep = Color(0xFF0E2A5C);
  static const Color ink = Color(0xFF14294F);
  static const Color inkSoft = Color(0xFF4A6389);

  static const Color marble = Color(0xFFF6FAFF);
  static const Color marbleShade = Color(0xFFDDE8F5);

  static const Color gold = Color(0xFFD9A227);
  static const Color goldLight = Color(0xFFFFD98A);
  static const Color goldDeep = Color(0xFF9C6F14);

  static const Color bolt = Color(0xFF2FC7FF);
  static const Color boltGlow = Color(0xFF9BEBFF);
  static const Color storm = Color(0xFF1B3E86);

  static const Color success = Color(0xFF1FA97A);
  static const Color danger = Color(0xFFD1503F);

  static const List<Color> skyGradient = <Color>[
    skyTop,
    skyMid,
    skyLow,
    skyHaze,
  ];

  static const List<Color> goldGradient = <Color>[
    Color(0xFFFFE9AE),
    goldLight,
    gold,
    goldDeep,
  ];

  static const List<Color> boltGradient = <Color>[boltGlow, bolt, storm];
}
