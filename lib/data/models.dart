import 'package:flutter/material.dart';

import '../core/palette.dart';

enum TrialCategory { body, mind, spirit, focus, social }

extension TrialCategoryX on TrialCategory {
  String get label => switch (this) {
    TrialCategory.body => 'Body',
    TrialCategory.mind => 'Mind',
    TrialCategory.spirit => 'Spirit',
    TrialCategory.focus => 'Focus',
    TrialCategory.social => 'Bonds',
  };

  IconData get icon => switch (this) {
    TrialCategory.body => Icons.fitness_center_rounded,
    TrialCategory.mind => Icons.auto_stories_rounded,
    TrialCategory.spirit => Icons.self_improvement_rounded,
    TrialCategory.focus => Icons.center_focus_strong_rounded,
    TrialCategory.social => Icons.favorite_rounded,
  };

  Color get color => switch (this) {
    TrialCategory.body => const Color(0xFFE0703C),
    TrialCategory.mind => const Color(0xFF3D6FD1),
    TrialCategory.spirit => const Color(0xFF7B5BD6),
    TrialCategory.focus => const Color(0xFF1FA97A),
    TrialCategory.social => const Color(0xFFD1497E),
  };

  String get patron => switch (this) {
    TrialCategory.body => 'Ares',
    TrialCategory.mind => 'Athena',
    TrialCategory.spirit => 'Apollo',
    TrialCategory.focus => 'Hermes',
    TrialCategory.social => 'Aphrodite',
  };
}

@immutable
class TrialTemplate {
  const TrialTemplate({
    required this.id,
    required this.title,
    required this.detail,
    required this.category,
    required this.reward,
    this.weight = 1,
  });

  final String id;
  final String title;
  final String detail;
  final TrialCategory category;
  final int reward;

  /// Relative chance of being drawn into a daily set.
  final int weight;
}

class DailyTrial {
  DailyTrial({required this.templateId, this.done = false, this.reward = 0});

  final String templateId;
  bool done;
  int reward;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': templateId,
    'done': done,
    'reward': reward,
  };

  static DailyTrial fromJson(Map<String, dynamic> json) => DailyTrial(
    templateId: json['id'] as String,
    done: json['done'] as bool? ?? false,
    reward: json['reward'] as int? ?? 0,
  );
}

class DayRecord {
  DayRecord({
    required this.date,
    List<DailyTrial>? trials,
    Set<String>? habits,
    this.earned = 0,
    this.rerolls = 0,
    this.oracleRevealed = false,
  }) : trials = trials ?? <DailyTrial>[],
       habits = habits ?? <String>{};

  final String date;
  final List<DailyTrial> trials;
  final Set<String> habits;
  int earned;
  int rerolls;
  bool oracleRevealed;

  int get doneTrials => trials.where((DailyTrial t) => t.done).length;

  bool get allTrialsDone => trials.isNotEmpty && doneTrials == trials.length;

  bool get hasActivity => doneTrials > 0 || habits.isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'date': date,
    'trials': trials.map((DailyTrial t) => t.toJson()).toList(),
    'habits': habits.toList(),
    'earned': earned,
    'rerolls': rerolls,
    'oracle': oracleRevealed,
  };

  static DayRecord fromJson(Map<String, dynamic> json) => DayRecord(
    date: json['date'] as String,
    trials: (json['trials'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => DailyTrial.fromJson(e as Map<String, dynamic>))
        .toList(),
    habits: (json['habits'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => e as String)
        .toSet(),
    earned: json['earned'] as int? ?? 0,
    rerolls: json['rerolls'] as int? ?? 0,
    oracleRevealed: json['oracle'] as bool? ?? false,
  );
}

class Habit {
  Habit({
    required this.id,
    required this.title,
    required this.iconIndex,
    required this.colorIndex,
    required this.weekdays,
    required this.createdAt,
    this.reminderMinutes,
  });

  final String id;
  String title;
  int iconIndex;
  int colorIndex;

  /// ISO weekdays (1 = Monday) the habit is scheduled for.
  Set<int> weekdays;
  String createdAt;
  int? reminderMinutes;

  bool isScheduledOn(DateTime day) => weekdays.contains(day.weekday);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'icon': iconIndex,
    'color': colorIndex,
    'weekdays': weekdays.toList(),
    'createdAt': createdAt,
    'reminder': reminderMinutes,
  };

  static Habit fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'] as String,
    title: json['title'] as String,
    iconIndex: json['icon'] as int? ?? 0,
    colorIndex: json['color'] as int? ?? 0,
    weekdays: (json['weekdays'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => e as int)
        .toSet(),
    createdAt: json['createdAt'] as String? ?? '',
    reminderMinutes: json['reminder'] as int?,
  );
}

class PlanTask {
  PlanTask({
    required this.id,
    required this.title,
    required this.date,
    this.minutesOfDay,
    this.done = false,
    this.reminder = false,
  });

  final String id;
  String title;
  String date;
  int? minutesOfDay;
  bool done;
  bool reminder;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'date': date,
    'minutes': minutesOfDay,
    'done': done,
    'reminder': reminder,
  };

  static PlanTask fromJson(Map<String, dynamic> json) => PlanTask(
    id: json['id'] as String,
    title: json['title'] as String,
    date: json['date'] as String,
    minutesOfDay: json['minutes'] as int?,
    done: json['done'] as bool? ?? false,
    reminder: json['reminder'] as bool? ?? false,
  );
}

@immutable
class Blessing {
  const Blessing({
    this.flatPerTrial = 0,
    this.category,
    this.categoryMultiplier = 0,
    this.globalMultiplier = 0,
    this.perfectDayBonus = 0,
  });

  final int flatPerTrial;
  final TrialCategory? category;
  final double categoryMultiplier;
  final double globalMultiplier;
  final int perfectDayBonus;
}

@immutable
class Deity {
  const Deity({
    required this.id,
    required this.name,
    required this.domain,
    required this.icon,
    required this.color,
    required this.blessingText,
    required this.blessing,
  });

  final String id;
  final String name;
  final String domain;
  final IconData icon;
  final Color color;
  final String blessingText;
  final Blessing blessing;
}

@immutable
class Structure {
  const Structure({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.deityId,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;
  final int cost;
  final String deityId;
  final IconData icon;
}

@immutable
class OracleReading {
  const OracleReading({
    required this.cardName,
    required this.cardMeaning,
    required this.cardIcon,
    required this.luckyColorName,
    required this.luckyColor,
    required this.luckyNumber,
    required this.energy,
    required this.luck,
    required this.quote,
    required this.quoteAuthor,
  });

  final String cardName;
  final String cardMeaning;
  final IconData cardIcon;
  final String luckyColorName;
  final Color luckyColor;
  final int luckyNumber;
  final int energy;
  final int luck;
  final String quote;
  final String quoteAuthor;
}

class AppSettings {
  AppSettings({
    this.notificationsEnabled = false,
    this.morningReminder = true,
    this.morningMinutes = 9 * 60,
    this.eveningReminder = true,
    this.eveningMinutes = 21 * 60,
    this.reducedMotion = false,
    this.trialsPerDay = 5,
  });

  bool notificationsEnabled;
  bool morningReminder;
  int morningMinutes;
  bool eveningReminder;
  int eveningMinutes;
  bool reducedMotion;
  int trialsPerDay;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'notifications': notificationsEnabled,
    'morning': morningReminder,
    'morningMinutes': morningMinutes,
    'evening': eveningReminder,
    'eveningMinutes': eveningMinutes,
    'reducedMotion': reducedMotion,
    'trialsPerDay': trialsPerDay,
  };

  static AppSettings fromJson(Map<String, dynamic> json) => AppSettings(
    notificationsEnabled: json['notifications'] as bool? ?? false,
    morningReminder: json['morning'] as bool? ?? true,
    morningMinutes: json['morningMinutes'] as int? ?? 9 * 60,
    eveningReminder: json['evening'] as bool? ?? true,
    eveningMinutes: json['eveningMinutes'] as int? ?? 21 * 60,
    reducedMotion: json['reducedMotion'] as bool? ?? false,
    trialsPerDay: (json['trialsPerDay'] as int? ?? 5).clamp(3, 7),
  );
}

abstract final class HabitStyle {
  static const List<IconData> icons = <IconData>[
    Icons.local_drink_rounded,
    Icons.directions_walk_rounded,
    Icons.menu_book_rounded,
    Icons.self_improvement_rounded,
    Icons.bedtime_rounded,
    Icons.fitness_center_rounded,
    Icons.translate_rounded,
    Icons.brush_rounded,
    Icons.piano_rounded,
    Icons.eco_rounded,
    Icons.code_rounded,
    Icons.phone_iphone_rounded,
  ];

  static const List<Color> colors = <Color>[
    Color(0xFF3D6FD1),
    Color(0xFF1FA97A),
    Color(0xFFE0703C),
    Color(0xFF7B5BD6),
    Color(0xFFD1497E),
    Color(0xFF16A0B8),
    Palette.gold,
    Color(0xFF5C6BC0),
  ];

  static IconData icon(int index) => icons[index % icons.length];

  static Color color(int index) => colors[index % colors.length];
}
