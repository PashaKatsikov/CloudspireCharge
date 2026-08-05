import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';
import 'habit_editor.dart';
import 'task_editor.dart';

class DayScreen extends StatefulWidget {
  const DayScreen({super.key});

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  int _tab = 0;
  late DateTime _plannerDay = DayKey.today();

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'YOUR DAY',
                    style: TextStyle(
                      fontFamily: AppTheme.display,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      color: Palette.deep,
                    ),
                  ),
                ),
                LightningPill(amount: app.lightning),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Segmented(
              index: _tab,
              labels: const <String>['Habits', 'Planner'],
              onChanged: (int i) => setState(() => _tab = i),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _tab == 0
                ? _HabitsTab(app: app)
                : _PlannerTab(
                    app: app,
                    day: _plannerDay,
                    onDayChanged: (DateTime d) =>
                        setState(() => _plannerDay = d),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.index,
    required this.labels,
    required this.onChanged,
  });

  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.72),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        children: List<Widget>.generate(labels.length, (int i) {
          final bool active = i == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: active
                      ? const LinearGradient(
                          colors: <Color>[Color(0xFFFFE9AE), Palette.goldLight],
                        )
                      : null,
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 13.5,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: active ? Palette.deep : Palette.inkSoft,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ------------------------------------------------------------------- habits

class _HabitsTab extends StatelessWidget {
  const _HabitsTab({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final List<Habit> todays = app.habitsFor(app.today);
    final List<Habit> others = app.habits
        .where((Habit h) => !h.isScheduledOn(app.today))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      children: <Widget>[
        if (app.habits.isEmpty)
          EmptyState(
            icon: Icons.repeat_rounded,
            artwork: Art.column,
            title: 'No habits yet',
            message:
                'Habits are the columns of your temple. Add one and check it '
                'off every day to keep it standing.',
            action: OlympusButton(
              label: 'Add a habit',
              icon: Icons.add_rounded,
              onPressed: () => openHabitEditor(context, app),
            ),
          )
        else ...<Widget>[
          SectionHeader(
            title: 'Scheduled today',
            subtitle: todays.isEmpty
                ? 'Nothing scheduled for today. Enjoy the calm.'
                : '${todays.where((Habit h) => app.isHabitDone(h.id, DayKey.todayKey())).length} of ${todays.length} done',
            trailing: OlympusButton(
              label: 'New',
              icon: Icons.add_rounded,
              tone: OlympusButtonTone.quiet,
              onPressed: () => openHabitEditor(context, app),
            ),
          ),
          ...todays.map((Habit h) => _HabitTile(app: app, habit: h)),
          if (others.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            const SectionHeader(
              title: 'Other days',
              subtitle: 'Not scheduled for today.',
            ),
            ...others.map(
              (Habit h) => _HabitTile(app: app, habit: h, dimmed: true),
            ),
          ],
        ],
      ],
    );
  }
}

class _HabitTile extends StatelessWidget {
  const _HabitTile({
    required this.app,
    required this.habit,
    this.dimmed = false,
  });

  final AppState app;
  final Habit habit;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final bool done = app.isHabitDone(habit.id, DayKey.todayKey());
    final Color color = HabitStyle.color(habit.colorIndex);
    final int streak = app.habitStreak(habit);

    return Opacity(
      opacity: dimmed ? 0.6 : 1,
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        tint: done ? const Color(0xFFF2FBF6) : null,
        onTap: dimmed
            ? null
            : () {
                final int delta = app.toggleHabit(habit.id);
                app.pushWidget();
                showLightningToast(context, delta);
              },
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: color.withValues(alpha: 0.16),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(
                HabitStyle.icon(habit.iconIndex),
                color: color,
                size: 21,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    habit.title,
                    style: TextStyle(
                      fontFamily: AppTheme.display,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Palette.deep,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 13,
                        color: streak > 0 ? Palette.gold : Palette.inkSoft,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$streak day streak',
                        style: const TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 11.5,
                          color: Palette.inkSoft,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          _weekdayLabel(habit.weekdays),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.body,
                            fontSize: 11.5,
                            color: Palette.inkSoft,
                          ),
                        ),
                      ),
                      if (habit.reminderMinutes != null) ...<Widget>[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.notifications_active_rounded,
                          size: 12,
                          color: Palette.inkSoft,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          DayKey.clockLabel(habit.reminderMinutes!),
                          style: const TextStyle(
                            fontFamily: AppTheme.body,
                            fontSize: 11.5,
                            color: Palette.inkSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => openHabitEditor(context, app, habit: habit),
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: Palette.inkSoft,
              ),
            ),
            if (!dimmed)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? Palette.success : Colors.transparent,
                  border: Border.all(
                    color: done
                        ? Palette.success
                        : Palette.inkSoft.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: Colors.white,
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  static String _weekdayLabel(Set<int> days) {
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && !days.contains(6) && !days.contains(7)) {
      return 'Weekdays';
    }
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return 'Weekends';
    }
    final List<int> sorted = days.toList()..sort();
    return sorted.map((int d) => DayKey.weekdayShort[d - 1]).join(' ');
  }
}

// ------------------------------------------------------------------ planner

class _PlannerTab extends StatelessWidget {
  const _PlannerTab({
    required this.app,
    required this.day,
    required this.onDayChanged,
  });

  final AppState app;
  final DateTime day;
  final ValueChanged<DateTime> onDayChanged;

  @override
  Widget build(BuildContext context) {
    final String key = DayKey.of(day);
    final List<PlanTask> tasks = app.tasksFor(key);
    final int done = tasks.where((PlanTask t) => t.done).length;

    return Column(
      children: <Widget>[
        _WeekStrip(selected: day, onChanged: onDayChanged, app: app),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
            children: <Widget>[
              SectionHeader(
                title: DayKey.pretty(day),
                subtitle: tasks.isEmpty
                    ? 'Nothing planned yet.'
                    : '$done of ${tasks.length} finished',
                trailing: OlympusButton(
                  label: 'Add',
                  icon: Icons.add_rounded,
                  tone: OlympusButtonTone.quiet,
                  onPressed: () => openTaskEditor(context, app, dayKey: key),
                ),
              ),
              if (tasks.isEmpty)
                EmptyState(
                  icon: Icons.event_note_rounded,
                  artwork: Art.scroll,
                  title: 'An empty scroll',
                  message:
                      'Plan the day in a few lines. Fate favours those who '
                      'draft their own map.',
                  action: OlympusButton(
                    label: 'Plan something',
                    icon: Icons.add_rounded,
                    onPressed: () => openTaskEditor(context, app, dayKey: key),
                  ),
                )
              else
                ...tasks.map((PlanTask t) => _TaskTile(app: app, task: t)),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.onChanged,
    required this.app,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final DateTime today = DayKey.today();
    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 21,
        itemBuilder: (BuildContext context, int index) {
          final DateTime date = today.add(Duration(days: index - 3));
          final bool active = DayKey.of(date) == DayKey.of(selected);
          final bool isToday = DayKey.of(date) == DayKey.of(today);
          final int taskCount = app.tasksFor(DayKey.of(date)).length;

          return GestureDetector(
            onTap: () => onChanged(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 52,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: active
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[Color(0xFFFFE9AE), Palette.goldLight],
                      )
                    : null,
                color: active ? null : Colors.white.withValues(alpha: 0.7),
                border: Border.all(
                  color: isToday && !active
                      ? Palette.gold
                      : Colors.white.withValues(alpha: 0.9),
                  width: isToday && !active ? 1.6 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    DayKey.weekdayLetter[date.weekday - 1],
                    style: TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: active ? Palette.deep : Palette.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontFamily: AppTheme.display,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: active ? Palette.deep : Palette.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: taskCount > 0
                          ? (active ? Palette.deep : Palette.storm)
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.app, required this.task});

  final AppState app;
  final PlanTask task;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey<String>(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24, bottom: 12),
        child: const Icon(Icons.delete_outline_rounded, color: Palette.danger),
      ),
      onDismissed: (_) => app.removeTask(task.id),
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        tint: task.done ? const Color(0xFFF2FBF6) : null,
        onTap: () {
          final int delta = app.toggleTask(task.id);
          showLightningToast(context, delta);
        },
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: task.done ? Palette.success : Colors.transparent,
                border: Border.all(
                  color: task.done
                      ? Palette.success
                      : Palette.inkSoft.withValues(alpha: 0.45),
                  width: 2,
                ),
              ),
              child: task.done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    task.title,
                    style: TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: task.done ? Palette.inkSoft : Palette.ink,
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (task.minutesOfDay != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: Palette.inkSoft,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DayKey.clockLabel(task.minutesOfDay!),
                          style: const TextStyle(
                            fontFamily: AppTheme.body,
                            fontSize: 11.5,
                            color: Palette.inkSoft,
                          ),
                        ),
                        if (task.reminder) ...<Widget>[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.notifications_active_rounded,
                            size: 12,
                            color: Palette.storm,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: () =>
                  openTaskEditor(context, app, dayKey: task.date, task: task),
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: Palette.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
