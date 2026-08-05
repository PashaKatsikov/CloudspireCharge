import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/day_key.dart';
import '../data/game_data.dart';
import '../data/models.dart';
import '../data/oracle_catalog.dart';
import '../data/pantheon_catalog.dart';
import '../data/storage.dart';
import '../data/trial_catalog.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';

class TrialView {
  const TrialView({required this.template, required this.entry});

  final TrialTemplate template;
  final DailyTrial entry;

  bool get done => entry.done;
}

/// Lightning granted by side activities, kept small so trials stay the core.
const int kHabitReward = 5;
const int kTaskReward = 3;
const int kMaxRerolls = 2;
const int kMaxStoredDays = 730;

class AppState extends ChangeNotifier {
  AppState(this._storage) : _data = _storage.load() {
    _ensureToday();
  }

  final Storage _storage;
  GameData _data;

  String _todayKey = DayKey.todayKey();

  // ---------------------------------------------------------------- getters

  GameData get data => _data;
  AppSettings get settings => _data.settings;
  int get lightning => _data.lightning;
  int get lifetimeLightning => _data.lifetimeLightning;
  int get trialsCompleted => _data.trialsCompleted;
  int get bestStreak => _data.bestStreak;
  int get perfectDays => _data.perfectDays;
  bool get onboarded => _data.onboarded;
  List<Habit> get habits => List<Habit>.unmodifiable(_data.habits);

  DateTime get today => DayKey.parse(_todayKey);

  int get currentStreak {
    final String? last = _data.lastActiveDay;
    if (last == null) return 0;
    final int gap = DayKey.daysBetween(DayKey.parse(last), DayKey.today());
    return gap <= 1 ? _data.currentStreak : 0;
  }

  DayRecord get todayRecord => _data.days[_todayKey]!;

  List<TrialView> get todayTrials => todayRecord.trials
      .map((DailyTrial entry) {
        final TrialTemplate? template = TrialCatalog.byId(entry.templateId);
        return template == null
            ? null
            : TrialView(template: template, entry: entry);
      })
      .whereType<TrialView>()
      .toList(growable: false);

  int get rerollsLeft =>
      (kMaxRerolls - todayRecord.rerolls).clamp(0, kMaxRerolls);

  Set<String> get builtStructures => _data.structures;
  Set<String> get unlockedDeities => _data.deities;

  List<Deity> get pantheon => PantheonCatalog.deities
      .where((Deity d) => _data.deities.contains(d.id))
      .toList(growable: false);

  double get restoration =>
      _data.structures.length / PantheonCatalog.structures.length;

  int get restorationPercent => (restoration * 100).round();

  Structure? get nextStructure {
    for (final Structure s in PantheonCatalog.structures) {
      if (!_data.structures.contains(s.id)) return s;
    }
    return null;
  }

  OracleReading get oracle => OracleCatalog.readingFor(today);

  bool get oracleRevealed => todayRecord.oracleRevealed;

  String get zeusLine => MotivationCatalog.lineFor(today);

  List<PlanTask> tasksFor(String dayKey) =>
      _data.tasks.where((PlanTask t) => t.date == dayKey).toList()
        ..sort((PlanTask a, PlanTask b) {
          final int am = a.minutesOfDay ?? 24 * 60 + 1;
          final int bm = b.minutesOfDay ?? 24 * 60 + 1;
          if (am != bm) return am.compareTo(bm);
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });

  List<PlanTask> get todayTasks => tasksFor(_todayKey);

  List<Habit> habitsFor(DateTime day) => _data.habits
      .where((Habit h) => h.isScheduledOn(day))
      .toList(growable: false);

  bool isHabitDone(String habitId, String dayKey) =>
      _data.days[dayKey]?.habits.contains(habitId) ?? false;

  DayRecord? recordFor(String dayKey) => _data.days[dayKey];

  // ------------------------------------------------------------- day rollover

  /// Called on launch and on resume: rolls the calendar forward if needed.
  bool refreshDay() {
    final String key = DayKey.todayKey();
    if (key == _todayKey && _data.days.containsKey(key)) return false;
    _todayKey = key;
    _ensureToday();
    _persist();
    notifyListeners();
    return true;
  }

  void _ensureToday() {
    _todayKey = DayKey.todayKey();
    final DayRecord record = _data.days.putIfAbsent(
      _todayKey,
      () => DayRecord(date: _todayKey),
    );
    if (record.trials.isEmpty) {
      record.trials.addAll(_rollTrials(_todayKey, settings.trialsPerDay));
    } else if (record.trials.length < settings.trialsPerDay) {
      final Set<String> used = record.trials
          .map((DailyTrial t) => t.templateId)
          .toSet();
      final List<DailyTrial> extra = _rollTrials(
        _todayKey,
        settings.trialsPerDay,
      ).where((DailyTrial t) => !used.contains(t.templateId)).toList();
      record.trials.addAll(
        extra.take(settings.trialsPerDay - record.trials.length),
      );
    }
    _prune();
  }

  /// Deterministic per-day draw so reinstalling mid-day cannot reroll for free.
  List<DailyTrial> _rollTrials(String dayKey, int count) {
    final DateTime day = DayKey.parse(dayKey);
    final Random random = Random(
      day.year * 10000 + day.month * 100 + day.day + 7919,
    );

    final List<TrialCategory> order = List<TrialCategory>.of(
      TrialCategory.values,
    )..shuffle(random);

    final Set<String> picked = <String>{};
    final List<DailyTrial> result = <DailyTrial>[];

    void take(Iterable<TrialTemplate> pool) {
      final List<TrialTemplate> weighted = <TrialTemplate>[];
      for (final TrialTemplate t in pool) {
        if (picked.contains(t.id)) continue;
        for (int i = 0; i < t.weight; i++) {
          weighted.add(t);
        }
      }
      if (weighted.isEmpty) return;
      final TrialTemplate chosen = weighted[random.nextInt(weighted.length)];
      picked.add(chosen.id);
      result.add(DailyTrial(templateId: chosen.id));
    }

    // One trial from each category first, so a day never feels one-note.
    for (final TrialCategory category in order) {
      if (result.length >= count) break;
      take(TrialCatalog.all.where((TrialTemplate t) => t.category == category));
    }
    while (result.length < count) {
      final int before = result.length;
      take(TrialCatalog.all);
      if (result.length == before) break;
    }
    return result;
  }

  void _prune() {
    if (_data.days.length <= kMaxStoredDays) return;
    final List<String> keys = _data.days.keys.toList()..sort();
    for (final String key in keys.take(_data.days.length - kMaxStoredDays)) {
      _data.days.remove(key);
    }
  }

  // -------------------------------------------------------------- blessings

  int rewardFor(TrialTemplate template) {
    double multiplier = 1;
    int flat = 0;
    for (final Deity deity in pantheon) {
      multiplier += deity.blessing.globalMultiplier;
      if (deity.blessing.category == template.category) {
        multiplier += deity.blessing.categoryMultiplier;
      }
      flat += deity.blessing.flatPerTrial;
    }
    return (template.reward * multiplier).round() + flat;
  }

  int get perfectDayBonus => pantheon.fold<int>(
    0,
    (int sum, Deity d) => sum + d.blessing.perfectDayBonus,
  );

  // ----------------------------------------------------------------- trials

  /// Returns the lightning delta so the UI can celebrate the exact amount.
  int toggleTrial(String templateId) {
    final DayRecord record = todayRecord;
    final int index = record.trials.indexWhere(
      (DailyTrial t) => t.templateId == templateId,
    );
    if (index < 0) return 0;
    final DailyTrial entry = record.trials[index];
    final TrialTemplate? template = TrialCatalog.byId(templateId);
    if (template == null) return 0;

    final bool wasPerfect = record.allTrialsDone;
    int delta;
    if (entry.done) {
      delta = -entry.reward;
      entry.done = false;
      entry.reward = 0;
      _data.trialsCompleted = max(0, _data.trialsCompleted - 1);
      if (wasPerfect) _data.perfectDays = max(0, _data.perfectDays - 1);
    } else {
      delta = rewardFor(template);
      entry.done = true;
      entry.reward = delta;
      _data.trialsCompleted++;
      if (record.allTrialsDone) {
        final int bonus = perfectDayBonus;
        delta += bonus;
        entry.reward += bonus;
        _data.perfectDays++;
      }
    }

    _applyLightning(delta, record);
    _syncStreakWithToday(record);
    _persist();
    notifyListeners();
    return delta;
  }

  bool rerollTrial(String templateId) {
    if (rerollsLeft <= 0) return false;
    final DayRecord record = todayRecord;
    final int index = record.trials.indexWhere(
      (DailyTrial t) => t.templateId == templateId,
    );
    if (index < 0 || record.trials[index].done) return false;

    final Set<String> used = record.trials
        .map((DailyTrial t) => t.templateId)
        .toSet();
    final List<TrialTemplate> pool = TrialCatalog.all
        .where((TrialTemplate t) => !used.contains(t.id))
        .toList();
    if (pool.isEmpty) return false;

    final Random random = Random(
      DateTime.now().microsecondsSinceEpoch ^ templateId.hashCode,
    );
    record.trials[index] = DailyTrial(
      templateId: pool[random.nextInt(pool.length)].id,
    );
    record.rerolls++;
    _persist();
    notifyListeners();
    return true;
  }

  /// Keeps the streak in step with whether today has any activity left on it.
  void _syncStreakWithToday(DayRecord record) {
    final bool active = record.hasActivity;
    if (active && _data.lastActiveDay != _todayKey) {
      _advanceStreak();
    } else if (!active && _data.lastActiveDay == _todayKey) {
      _rollbackStreak();
    }
  }

  void _advanceStreak() {
    final String? last = _data.lastActiveDay;
    if (last == null) {
      _data.currentStreak = 1;
    } else {
      final int gap = DayKey.daysBetween(DayKey.parse(last), DayKey.today());
      _data.currentStreak = gap == 1 ? _data.currentStreak + 1 : 1;
    }
    _data.lastActiveDay = _todayKey;
    _data.bestStreak = max(_data.bestStreak, _data.currentStreak);
  }

  void _rollbackStreak() {
    if (_data.lastActiveDay != _todayKey) return;
    _data.currentStreak = max(0, _data.currentStreak - 1);
    final String previous = DayKey.of(
      DayKey.today().subtract(const Duration(days: 1)),
    );
    _data.lastActiveDay = _data.currentStreak == 0 ? null : previous;
  }

  void _applyLightning(int delta, DayRecord record) {
    _data.lightning = max(0, _data.lightning + delta);
    record.earned = max(0, record.earned + delta);
    if (delta > 0) _data.lifetimeLightning += delta;
  }

  // ----------------------------------------------------------------- habits

  void addHabit({
    required String title,
    required int iconIndex,
    required int colorIndex,
    required Set<int> weekdays,
    int? reminderMinutes,
  }) {
    _data.habits.add(
      Habit(
        id: 'h${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        iconIndex: iconIndex,
        colorIndex: colorIndex,
        weekdays: weekdays.isEmpty ? <int>{1, 2, 3, 4, 5, 6, 7} : weekdays,
        createdAt: _todayKey,
        reminderMinutes: reminderMinutes,
      ),
    );
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  void updateHabit(
    String id, {
    String? title,
    int? iconIndex,
    int? colorIndex,
    Set<int>? weekdays,
    int? reminderMinutes,
    bool clearReminder = false,
  }) {
    final Habit? habit = _data.habits.cast<Habit?>().firstWhere(
      (Habit? h) => h?.id == id,
      orElse: () => null,
    );
    if (habit == null) return;
    if (title != null) habit.title = title;
    if (iconIndex != null) habit.iconIndex = iconIndex;
    if (colorIndex != null) habit.colorIndex = colorIndex;
    if (weekdays != null && weekdays.isNotEmpty) habit.weekdays = weekdays;
    if (clearReminder) {
      habit.reminderMinutes = null;
    } else if (reminderMinutes != null) {
      habit.reminderMinutes = reminderMinutes;
    }
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  void removeHabit(String id) {
    _data.habits.removeWhere((Habit h) => h.id == id);
    for (final DayRecord record in _data.days.values) {
      record.habits.remove(id);
    }
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  int toggleHabit(String habitId) {
    final DayRecord record = todayRecord;
    int delta;
    if (record.habits.contains(habitId)) {
      record.habits.remove(habitId);
      delta = -kHabitReward;
    } else {
      record.habits.add(habitId);
      delta = kHabitReward;
    }
    _applyLightning(delta, record);
    _syncStreakWithToday(record);
    _persist();
    notifyListeners();
    return delta;
  }

  int habitStreak(Habit habit) {
    int streak = 0;
    DateTime cursor = DayKey.today();
    // Today is allowed to be unfinished without breaking the count.
    if (!(_data.days[DayKey.of(cursor)]?.habits.contains(habit.id) ?? false)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    for (int i = 0; i < 400; i++) {
      if (!habit.isScheduledOn(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      final bool done =
          _data.days[DayKey.of(cursor)]?.habits.contains(habit.id) ?? false;
      if (!done) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  // ---------------------------------------------------------------- planner

  void addTask({
    required String title,
    required String dayKey,
    int? minutesOfDay,
    bool reminder = false,
  }) {
    _data.tasks.add(
      PlanTask(
        id: 't${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        date: dayKey,
        minutesOfDay: minutesOfDay,
        reminder: reminder && minutesOfDay != null,
      ),
    );
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  void updateTask(
    String id, {
    String? title,
    int? minutesOfDay,
    bool clearTime = false,
    bool? reminder,
  }) {
    final PlanTask? task = _data.tasks.cast<PlanTask?>().firstWhere(
      (PlanTask? t) => t?.id == id,
      orElse: () => null,
    );
    if (task == null) return;
    if (title != null) task.title = title;
    if (clearTime) {
      task.minutesOfDay = null;
      task.reminder = false;
    } else if (minutesOfDay != null) {
      task.minutesOfDay = minutesOfDay;
    }
    if (reminder != null) task.reminder = reminder && task.minutesOfDay != null;
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  void removeTask(String id) {
    _data.tasks.removeWhere((PlanTask t) => t.id == id);
    _persist();
    _syncNotifications();
    notifyListeners();
  }

  int toggleTask(String id) {
    final PlanTask? task = _data.tasks.cast<PlanTask?>().firstWhere(
      (PlanTask? t) => t?.id == id,
      orElse: () => null,
    );
    if (task == null) return 0;
    task.done = !task.done;
    final int delta = task.done ? kTaskReward : -kTaskReward;
    _applyLightning(delta, todayRecord);
    _persist();
    notifyListeners();
    return delta;
  }

  // ------------------------------------------------------------- structures

  bool canAfford(Structure structure) => _data.lightning >= structure.cost;

  bool isUnlockedForBuild(Structure structure) {
    final int index = PantheonCatalog.structures.indexOf(structure);
    if (index <= 0) return true;
    return _data.structures.contains(PantheonCatalog.structures[index - 1].id);
  }

  Deity? build(Structure structure) {
    if (_data.structures.contains(structure.id)) return null;
    if (!isUnlockedForBuild(structure) || !canAfford(structure)) return null;
    _data.lightning -= structure.cost;
    _data.structures.add(structure.id);
    _data.deities.add(structure.deityId);
    _persist();
    notifyListeners();
    return PantheonCatalog.deity(structure.deityId);
  }

  // ------------------------------------------------------------------ oracle

  void revealOracle() {
    if (todayRecord.oracleRevealed) return;
    todayRecord.oracleRevealed = true;
    _persist();
    notifyListeners();
  }

  // ---------------------------------------------------------------- settings

  Future<void> updateSettings(AppSettings next) async {
    _data.settings = next;
    _ensureToday();
    _persist();
    notifyListeners();
    await _syncNotifications();
  }

  Future<bool> enableNotifications() async {
    final bool granted = await NotificationService.instance.requestPermission();
    settings.notificationsEnabled = granted;
    _persist();
    notifyListeners();
    await _syncNotifications();
    return granted;
  }

  Future<void> disableNotifications() async {
    settings.notificationsEnabled = false;
    _persist();
    notifyListeners();
    await NotificationService.instance.cancelAll();
  }

  void completeOnboarding() {
    _data.onboarded = true;
    _persist();
    notifyListeners();
  }

  Future<void> resetEverything() async {
    await _storage.wipe();
    _data = GameData();
    _ensureToday();
    await _storage.save(_data);
    notifyListeners();
    await _syncNotifications();
    await pushWidget();
  }

  // ------------------------------------------------------------------- stats

  /// Trials completed per day for the last [days] days, oldest first.
  List<int> recentTrialCounts(int days) {
    final DateTime today = DayKey.today();
    return List<int>.generate(days, (int i) {
      final DateTime day = today.subtract(Duration(days: days - 1 - i));
      return _data.days[DayKey.of(day)]?.doneTrials ?? 0;
    });
  }

  List<int> recentLightning(int days) {
    final DateTime today = DayKey.today();
    return List<int>.generate(days, (int i) {
      final DateTime day = today.subtract(Duration(days: days - 1 - i));
      return _data.days[DayKey.of(day)]?.earned ?? 0;
    });
  }

  Map<TrialCategory, int> categoryTotals() {
    final Map<TrialCategory, int> totals = <TrialCategory, int>{
      for (final TrialCategory c in TrialCategory.values) c: 0,
    };
    for (final DayRecord record in _data.days.values) {
      for (final DailyTrial trial in record.trials) {
        if (!trial.done) continue;
        final TrialTemplate? template = TrialCatalog.byId(trial.templateId);
        if (template == null) continue;
        totals[template.category] = totals[template.category]! + 1;
      }
    }
    return totals;
  }

  /// 0 = untouched, 1 = everything scheduled that day was completed.
  double intensityFor(DateTime day) {
    final DayRecord? record = _data.days[DayKey.of(day)];
    if (record == null || !record.hasActivity) return 0;
    final int scheduledHabits = _data.habits
        .where((Habit h) => h.isScheduledOn(day))
        .length;
    final int total = record.trials.length + scheduledHabits;
    if (total == 0) return record.hasActivity ? 1 : 0;
    final int done = record.doneTrials + record.habits.length;
    return (done / total).clamp(0.05, 1);
  }

  int get activeDays =>
      _data.days.values.where((DayRecord r) => r.hasActivity).length;

  // ------------------------------------------------------------------ system

  void _persist() => _storage.scheduleSave(_data);

  Future<void> _syncNotifications() => NotificationService.instance.sync(
    settings: settings,
    habits: _data.habits,
    tasks: _data.tasks,
  );

  Future<void> pushWidget() async {
    final DayRecord record = todayRecord;
    await WidgetService.push(
      lightning: _data.lightning,
      trialsDone: record.doneTrials,
      trialsTotal: record.trials.length,
      streak: currentStreak,
      restorationPercent: restorationPercent,
      headline: record.allTrialsDone
          ? 'All trials cleared. Olympus shines.'
          : nextStructure == null
          ? 'Olympus fully restored.'
          : 'Next build: ${nextStructure!.name}',
    );
  }

  Future<void> flush() => _storage.save(_data);
}
