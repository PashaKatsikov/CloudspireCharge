import 'package:flutter/material.dart';

import 'models.dart';

@immutable
class OracleCard {
  const OracleCard({
    required this.name,
    required this.meaning,
    required this.icon,
    required this.favor,
  });

  final String name;
  final String meaning;
  final IconData icon;
  final TrialCategory favor;
}

@immutable
class LuckyColor {
  const LuckyColor(this.name, this.color);

  final String name;
  final Color color;
}

@immutable
class Quote {
  const Quote(this.text, this.author);

  final String text;
  final String author;
}

abstract final class OracleCatalog {
  static const List<OracleCard> cards = <OracleCard>[
    OracleCard(
      name: 'The Thunderbolt',
      meaning: 'Decide fast today. Hesitation costs more than a wrong turn.',
      icon: Icons.bolt_rounded,
      favor: TrialCategory.focus,
    ),
    OracleCard(
      name: 'The Owl',
      meaning: 'Watch before you act. The quiet detail is the important one.',
      icon: Icons.visibility_rounded,
      favor: TrialCategory.mind,
    ),
    OracleCard(
      name: 'The Laurel',
      meaning: 'Something you started earlier finally pays out. Accept it.',
      icon: Icons.emoji_events_rounded,
      favor: TrialCategory.spirit,
    ),
    OracleCard(
      name: 'The Lyre',
      meaning: 'Make room for beauty. Ten minutes of it will reset the day.',
      icon: Icons.music_note_rounded,
      favor: TrialCategory.spirit,
    ),
    OracleCard(
      name: 'The Hearth',
      meaning: 'Tend to home and rest. Recovery is also a form of progress.',
      icon: Icons.local_fire_department_rounded,
      favor: TrialCategory.social,
    ),
    OracleCard(
      name: 'The Labyrinth',
      meaning: 'A tangled task needs one thread, not one more plan.',
      icon: Icons.route_rounded,
      favor: TrialCategory.focus,
    ),
    OracleCard(
      name: 'The Ferryman',
      meaning: 'Let something end today. Endings free the hands.',
      icon: Icons.sailing_rounded,
      favor: TrialCategory.spirit,
    ),
    OracleCard(
      name: 'The Olive Branch',
      meaning: 'Peace is available if you speak first.',
      icon: Icons.spa_rounded,
      favor: TrialCategory.social,
    ),
    OracleCard(
      name: 'The Golden Fleece',
      meaning: 'An ambitious goal is closer than the fear suggests.',
      icon: Icons.workspace_premium_rounded,
      favor: TrialCategory.body,
    ),
    OracleCard(
      name: 'The Winged Sandals',
      meaning: 'Move quickly on small errands and the day opens up.',
      icon: Icons.directions_run_rounded,
      favor: TrialCategory.focus,
    ),
    OracleCard(
      name: 'The Column',
      meaning: 'Repeat the boring habit. Structure is built, not felt.',
      icon: Icons.view_column_rounded,
      favor: TrialCategory.focus,
    ),
    OracleCard(
      name: 'The Oracle Smoke',
      meaning: 'Not everything must be understood today. Gather data.',
      icon: Icons.blur_on_rounded,
      favor: TrialCategory.mind,
    ),
    OracleCard(
      name: 'The Trident',
      meaning: 'Three things matter today. Name them and cut the rest.',
      icon: Icons.grain_rounded,
      favor: TrialCategory.body,
    ),
    OracleCard(
      name: 'The Phoenix Feather',
      meaning: 'A restart is allowed. Yesterday does not own today.',
      icon: Icons.local_fire_department_outlined,
      favor: TrialCategory.spirit,
    ),
    OracleCard(
      name: 'The Amphora',
      meaning: 'Fill your reserves: water, sleep, savings, patience.',
      icon: Icons.water_drop_rounded,
      favor: TrialCategory.body,
    ),
    OracleCard(
      name: 'The Constellation',
      meaning: 'Zoom out. Today is one point in a longer line.',
      icon: Icons.auto_awesome_rounded,
      favor: TrialCategory.mind,
    ),
    OracleCard(
      name: 'The Shield',
      meaning: 'Protect your attention. Say no once and mean it.',
      icon: Icons.shield_moon_rounded,
      favor: TrialCategory.focus,
    ),
    OracleCard(
      name: 'The Chariot',
      meaning: 'Momentum is on your side. Add one more push.',
      icon: Icons.rocket_launch_rounded,
      favor: TrialCategory.body,
    ),
  ];

  static const List<LuckyColor> colors = <LuckyColor>[
    LuckyColor('Aegean Blue', Color(0xFF2A6FB0)),
    LuckyColor('Marble White', Color(0xFFF2F6FB)),
    LuckyColor('Laurel Gold', Color(0xFFD9A227)),
    LuckyColor('Storm Cyan', Color(0xFF2FC7FF)),
    LuckyColor('Olive Green', Color(0xFF6B8E23)),
    LuckyColor('Amphora Terracotta', Color(0xFFC0653C)),
    LuckyColor('Twilight Violet', Color(0xFF7B5BD6)),
    LuckyColor('Rose of Cyprus', Color(0xFFD1497E)),
    LuckyColor('Bronze', Color(0xFF9C6F14)),
    LuckyColor('Sea Foam', Color(0xFF7FD8C4)),
    LuckyColor('Ink Night', Color(0xFF14294F)),
    LuckyColor('Sunlit Amber', Color(0xFFEFB93B)),
  ];

  static const List<Quote> quotes = <Quote>[
    Quote('Know thyself.', 'Inscription at Delphi'),
    Quote('Nothing in excess.', 'Inscription at Delphi'),
    Quote(
      'We are what we repeatedly do. Excellence, then, is not an act but a habit.',
      'Aristotle',
    ),
    Quote('The unexamined life is not worth living.', 'Socrates'),
    Quote(
      'No man ever steps in the same river twice, for it is not the same river and he is not the same man.',
      'Heraclitus',
    ),
    Quote('Character is destiny.', 'Heraclitus'),
    Quote('Well begun is half done.', 'Aristotle'),
    Quote('Wonder is the beginning of wisdom.', 'Socrates'),
    Quote('The greatest wealth is to live content with little.', 'Plato'),
    Quote('The beginning is the most important part of the work.', 'Plato'),
    Quote(
      'First say to yourself what you would be; and then do what you have to do.',
      'Epictetus',
    ),
    Quote(
      'It is not what happens to you, but how you react to it that matters.',
      'Epictetus',
    ),
    Quote(
      'Waste no more time arguing what a good man should be. Be one.',
      'Marcus Aurelius',
    ),
    Quote(
      'You have power over your mind, not outside events.',
      'Marcus Aurelius',
    ),
    Quote(
      'The happiness of your life depends upon the quality of your thoughts.',
      'Marcus Aurelius',
    ),
    Quote('Not life, but good life, is to be chiefly valued.', 'Socrates'),
    Quote('Time is the wisest counsellor of all.', 'Pericles'),
    Quote('What we achieve inwardly will change outer reality.', 'Plutarch'),
    Quote(
      'The mind is not a vessel to be filled but a fire to be kindled.',
      'Plutarch',
    ),
    Quote('Patience is bitter, but its fruit is sweet.', 'Aristotle'),
    Quote(
      'He who is not contented with what he has, would not be contented with what he would like to have.',
      'Socrates',
    ),
    Quote(
      'Moderation is the silken string running through the pearl chain of all virtues.',
      'Aristotle',
    ),
    Quote('Big results require big ambitions.', 'Heraclitus'),
    Quote(
      'Difficulties strengthen the mind, as labour does the body.',
      'Seneca',
    ),
    Quote('Luck is what happens when preparation meets opportunity.', 'Seneca'),
    Quote('We suffer more often in imagination than in reality.', 'Seneca'),
    Quote('There is no easy way from the earth to the stars.', 'Seneca'),
    Quote('Let no man be called happy before his death.', 'Solon'),
    Quote('The measure of a man is what he does with power.', 'Plato'),
    Quote('Courage is knowing what not to fear.', 'Plato'),
    Quote('Everything flows.', 'Heraclitus'),
    Quote('To do two things at once is to do neither.', 'Publilius Syrus'),
    Quote('The greatest remedy for anger is delay.', 'Seneca'),
    Quote('Man is the measure of all things.', 'Protagoras'),
    Quote('Only the educated are free.', 'Epictetus'),
    Quote(
      'A society grows great when old men plant trees whose shade they will never sit in.',
      'Greek proverb',
    ),
  ];

  /// Deterministic reading: the same calendar day always yields the same fate.
  static OracleReading readingFor(DateTime day) {
    final int seed = day.year * 10000 + day.month * 100 + day.day;
    int hash(int salt) {
      int x = (seed * 2654435761 + salt * 40503) & 0x7FFFFFFF;
      x ^= x >> 13;
      x = (x * 1274126177) & 0x7FFFFFFF;
      x ^= x >> 16;
      return x & 0x7FFFFFFF;
    }

    final OracleCard card = cards[hash(11) % cards.length];
    final LuckyColor colour = colors[hash(29) % colors.length];
    final Quote quote = quotes[hash(97) % quotes.length];

    return OracleReading(
      cardName: card.name,
      cardMeaning: card.meaning,
      cardIcon: card.icon,
      luckyColorName: colour.name,
      luckyColor: colour.color,
      luckyNumber: 1 + hash(53) % 49,
      energy: 35 + hash(71) % 66,
      luck: 30 + hash(113) % 71,
      quote: quote.text,
      quoteAuthor: quote.author,
      favoredCategory: card.favor,
    );
  }
}

abstract final class MotivationCatalog {
  static const List<String> zeusLines = <String>[
    'Order is not kept by thunder alone. It is kept by small, daily acts.',
    'Olympus was not rebuilt in a day. It was rebuilt in many of them.',
    'Every trial you finish burns one more cloud away.',
    'You do not need to feel ready. You need to begin.',
    'The mountain does not move. You climb. That is the arrangement.',
    'Small charges, gathered daily, become a storm.',
    'I have watched heroes fail at great deeds and win at simple ones.',
    'Discipline is the quietest form of power.',
    'A day half-done still beats a day untouched.',
    'Consistency is the only offering I truly accept.',
    'Rest is permitted. Surrender is not.',
    'Your streak is a rope. Do not cut it for one lazy hour.',
  ];

  static String lineFor(DateTime day) {
    final int seed = day.year * 372 + day.month * 31 + day.day;
    return zeusLines[seed % zeusLines.length];
  }
}
