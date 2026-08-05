import 'package:flutter/material.dart';

import 'models.dart';

/// Structures are bought with lightning; each finished one wakes its patron.
abstract final class PantheonCatalog {
  static const List<Deity> deities = <Deity>[
    Deity(
      id: 'zeus',
      name: 'Zeus',
      domain: 'Keeper of Order',
      icon: Icons.bolt_rounded,
      color: Color(0xFF2FC7FF),
      blessingText: '+1 lightning from every trial you finish.',
      blessing: Blessing(flatPerTrial: 1),
    ),
    Deity(
      id: 'athena',
      name: 'Athena',
      domain: 'Wisdom & Strategy',
      icon: Icons.school_rounded,
      color: Color(0xFF3D6FD1),
      blessingText: 'Mind trials pay 30% more.',
      blessing: Blessing(
        category: TrialCategory.mind,
        categoryMultiplier: 0.30,
      ),
    ),
    Deity(
      id: 'ares',
      name: 'Ares',
      domain: 'Strength & Drive',
      icon: Icons.shield_rounded,
      color: Color(0xFFE0703C),
      blessingText: 'Body trials pay 30% more.',
      blessing: Blessing(
        category: TrialCategory.body,
        categoryMultiplier: 0.30,
      ),
    ),
    Deity(
      id: 'apollo',
      name: 'Apollo',
      domain: 'Light & Harmony',
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFEFB93B),
      blessingText: 'Spirit trials pay 30% more.',
      blessing: Blessing(
        category: TrialCategory.spirit,
        categoryMultiplier: 0.30,
      ),
    ),
    Deity(
      id: 'hermes',
      name: 'Hermes',
      domain: 'Speed & Focus',
      icon: Icons.speed_rounded,
      color: Color(0xFF1FA97A),
      blessingText: 'Focus trials pay 30% more.',
      blessing: Blessing(
        category: TrialCategory.focus,
        categoryMultiplier: 0.30,
      ),
    ),
    Deity(
      id: 'aphrodite',
      name: 'Aphrodite',
      domain: 'Bonds & Grace',
      icon: Icons.favorite_rounded,
      color: Color(0xFFD1497E),
      blessingText: 'Bond trials pay 30% more.',
      blessing: Blessing(
        category: TrialCategory.social,
        categoryMultiplier: 0.30,
      ),
    ),
    Deity(
      id: 'hera',
      name: 'Hera',
      domain: 'Constancy',
      icon: Icons.diamond_rounded,
      color: Color(0xFF9B6BD6),
      blessingText: 'A perfect day grants 25 bonus lightning.',
      blessing: Blessing(perfectDayBonus: 25),
    ),
    Deity(
      id: 'poseidon',
      name: 'Poseidon',
      domain: 'Tides & Flow',
      icon: Icons.waves_rounded,
      color: Color(0xFF16A0B8),
      blessingText: 'All trials pay 10% more.',
      blessing: Blessing(globalMultiplier: 0.10),
    ),
    Deity(
      id: 'demeter',
      name: 'Demeter',
      domain: 'Growth',
      icon: Icons.eco_rounded,
      color: Color(0xFF4CA359),
      blessingText: '+2 lightning from every trial you finish.',
      blessing: Blessing(flatPerTrial: 2),
    ),
    Deity(
      id: 'hephaestus',
      name: 'Hephaestus',
      domain: 'Craft & Repair',
      icon: Icons.construction_rounded,
      color: Color(0xFFB4643C),
      blessingText: 'A perfect day grants 35 bonus lightning.',
      blessing: Blessing(perfectDayBonus: 35),
    ),
    Deity(
      id: 'artemis',
      name: 'Artemis',
      domain: 'The Hunt',
      icon: Icons.nightlight_round,
      color: Color(0xFF5C6BC0),
      blessingText: 'All trials pay 15% more.',
      blessing: Blessing(globalMultiplier: 0.15),
    ),
    Deity(
      id: 'hestia',
      name: 'Hestia',
      domain: 'Hearth & Home',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFE0703C),
      blessingText: '+3 lightning from every trial you finish.',
      blessing: Blessing(flatPerTrial: 3),
    ),
    Deity(
      id: 'dionysus',
      name: 'Dionysus',
      domain: 'Joy & Release',
      icon: Icons.celebration_rounded,
      color: Color(0xFF8E4FBF),
      blessingText: 'All trials pay 20% more.',
      blessing: Blessing(globalMultiplier: 0.20),
    ),
    Deity(
      id: 'nike',
      name: 'Nike',
      domain: 'Victory',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFD9A227),
      blessingText: 'A perfect day grants 60 bonus lightning.',
      blessing: Blessing(perfectDayBonus: 60),
    ),
  ];

  static const List<Structure> structures = <Structure>[
    Structure(
      id: 'beacon',
      name: 'Storm Beacon',
      description: 'The first light above the cloud line.',
      cost: 40,
      deityId: 'zeus',
      icon: Icons.bolt_rounded,
    ),
    Structure(
      id: 'library',
      name: 'Owl Library',
      description: 'Scroll racks carved into living marble.',
      cost: 90,
      deityId: 'athena',
      icon: Icons.menu_book_rounded,
    ),
    Structure(
      id: 'bastion',
      name: 'Aegis Bastion',
      description: 'Bronze gates that never rust.',
      cost: 150,
      deityId: 'ares',
      icon: Icons.security_rounded,
    ),
    Structure(
      id: 'amphitheatre',
      name: 'Solar Amphitheatre',
      description: 'Sunlight bends into music here.',
      cost: 230,
      deityId: 'apollo',
      icon: Icons.theater_comedy_rounded,
    ),
    Structure(
      id: 'gate',
      name: 'Wingfoot Gate',
      description: 'A doorway that shortens every road.',
      cost: 320,
      deityId: 'hermes',
      icon: Icons.door_sliding_rounded,
    ),
    Structure(
      id: 'court',
      name: 'Rose Court',
      description: 'Gardens where friendships are replanted.',
      cost: 430,
      deityId: 'aphrodite',
      icon: Icons.local_florist_rounded,
    ),
    Structure(
      id: 'hall',
      name: 'Hall of Vows',
      description: 'Every promise kept adds a column.',
      cost: 560,
      deityId: 'hera',
      icon: Icons.account_balance_rounded,
    ),
    Structure(
      id: 'basin',
      name: 'Tidal Basin',
      description: 'Salt water pulled up to the clouds.',
      cost: 720,
      deityId: 'poseidon',
      icon: Icons.water_rounded,
    ),
    Structure(
      id: 'terrace',
      name: 'Harvest Terrace',
      description: 'Wheat that grows in thin mountain air.',
      cost: 900,
      deityId: 'demeter',
      icon: Icons.grass_rounded,
    ),
    Structure(
      id: 'forge',
      name: 'Skyward Forge',
      description: 'Where thunderbolts are hammered flat.',
      cost: 1120,
      deityId: 'hephaestus',
      icon: Icons.hardware_rounded,
    ),
    Structure(
      id: 'grove',
      name: 'Moonlit Grove',
      description: 'Silver deer graze between the pillars.',
      cost: 1380,
      deityId: 'artemis',
      icon: Icons.park_rounded,
    ),
    Structure(
      id: 'hearth',
      name: 'Eternal Hearth',
      description: 'The flame that keeps Olympus warm.',
      cost: 1680,
      deityId: 'hestia',
      icon: Icons.fireplace_rounded,
    ),
    Structure(
      id: 'pavilion',
      name: 'Vineyard Pavilion',
      description: 'Laughter finally returns to the mountain.',
      cost: 2050,
      deityId: 'dionysus',
      icon: Icons.wine_bar_rounded,
    ),
    Structure(
      id: 'throne',
      name: 'Sky Throne',
      description: 'Olympus restored. Zeus takes his seat again.',
      cost: 2600,
      deityId: 'nike',
      icon: Icons.chair_rounded,
    ),
  ];

  static final Map<String, Deity> _deityById = <String, Deity>{
    for (final Deity d in deities) d.id: d,
  };

  static final Map<String, Structure> _structureById = <String, Structure>{
    for (final Structure s in structures) s.id: s,
  };

  static Deity? deity(String id) => _deityById[id];

  static Structure? structure(String id) => _structureById[id];
}
