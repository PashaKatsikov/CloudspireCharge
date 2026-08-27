import 'models.dart';

/// The single serialisable blob that holds the whole save file.
class GameData {
  GameData({
    this.lightning = 0,
    this.lifetimeLightning = 0,
    this.trialsCompleted = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.perfectDays = 0,
    this.lastActiveDay,
    Map<String, DayRecord>? days,
    List<Habit>? habits,
    List<PlanTask>? tasks,
    Set<String>? structures,
    Set<String>? deities,
    AppSettings? settings,
    this.onboarded = false,
    this.laurelWeekKey,
  }) : days = days ?? <String, DayRecord>{},
       habits = habits ?? <Habit>[],
       tasks = tasks ?? <PlanTask>[],
       structures = structures ?? <String>{},
       deities = deities ?? <String>{},
       settings = settings ?? AppSettings();

  int lightning;
  int lifetimeLightning;
  int trialsCompleted;
  int currentStreak;
  int bestStreak;
  int perfectDays;
  String? lastActiveDay;
  final Map<String, DayRecord> days;
  final List<Habit> habits;
  final List<PlanTask> tasks;
  final Set<String> structures;
  final Set<String> deities;
  AppSettings settings;
  bool onboarded;
  String? laurelWeekKey;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version': 1,
    'lightning': lightning,
    'lifetime': lifetimeLightning,
    'trialsCompleted': trialsCompleted,
    'streak': currentStreak,
    'bestStreak': bestStreak,
    'perfectDays': perfectDays,
    'lastActiveDay': lastActiveDay,
    'days': days.map(
      (String key, DayRecord value) =>
          MapEntry<String, dynamic>(key, value.toJson()),
    ),
    'habits': habits.map((Habit h) => h.toJson()).toList(),
    'tasks': tasks.map((PlanTask t) => t.toJson()).toList(),
    'structures': structures.toList(),
    'deities': deities.toList(),
    'settings': settings.toJson(),
    'onboarded': onboarded,
    'laurelWeek': laurelWeekKey,
  };

  static GameData fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> rawDays =
        (json['days'] as Map<dynamic, dynamic>? ?? <dynamic, dynamic>{}).map(
          (dynamic key, dynamic value) =>
              MapEntry<String, dynamic>(key as String, value),
        );

    return GameData(
      lightning: json['lightning'] as int? ?? 0,
      lifetimeLightning: json['lifetime'] as int? ?? 0,
      trialsCompleted: json['trialsCompleted'] as int? ?? 0,
      currentStreak: json['streak'] as int? ?? 0,
      bestStreak: json['bestStreak'] as int? ?? 0,
      perfectDays: json['perfectDays'] as int? ?? 0,
      lastActiveDay: json['lastActiveDay'] as String?,
      days: rawDays.map(
        (String key, dynamic value) => MapEntry<String, DayRecord>(
          key,
          DayRecord.fromJson(value as Map<String, dynamic>),
        ),
      ),
      habits: (json['habits'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => Habit.fromJson(e as Map<String, dynamic>))
          .toList(),
      tasks: (json['tasks'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => PlanTask.fromJson(e as Map<String, dynamic>))
          .toList(),
      structures: (json['structures'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => e as String)
          .toSet(),
      deities: (json['deities'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => e as String)
          .toSet(),
      settings: AppSettings.fromJson(
        (json['settings'] as Map<dynamic, dynamic>? ?? <dynamic, dynamic>{})
            .map(
              (dynamic key, dynamic value) =>
                  MapEntry<String, dynamic>(key as String, value),
            ),
      ),
      onboarded: json['onboarded'] as bool? ?? false,
      laurelWeekKey: json['laurelWeek'] as String?,
    );
  }
}
