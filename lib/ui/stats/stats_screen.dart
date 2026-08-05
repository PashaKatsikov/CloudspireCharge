import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

/// Laurel-crowned headline number at the top of the chronicle.
class _LaurelHero extends StatelessWidget {
  const _LaurelHero({required this.value, required this.caption});

  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Image.asset(
                Art.wreath,
                height: 132,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              // The wreath opening sits a little above its centre.
              Align(
                alignment: const Alignment(0, -0.22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const LightningShard(size: 30, glow: true),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontFamily: AppTheme.display,
                        fontSize: 30,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: Palette.deep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Text(
          caption.toUpperCase(),
          style: const TextStyle(
            fontFamily: AppTheme.body,
            fontSize: 11,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w700,
            color: Palette.inkSoft,
          ),
        ),
      ],
    );
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late DateTime _month = DateTime(DayKey.today().year, DayKey.today().month);

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: <Widget>[
          const Text(
            'CHRONICLE',
            style: TextStyle(
              fontFamily: AppTheme.display,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              color: Palette.deep,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Everything you have charged so far.',
            style: const TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 12.5,
              color: Palette.inkSoft,
            ),
          ),
          const SizedBox(height: 8),
          _LaurelHero(
            value: '${app.lifetimeLightning}',
            caption: 'lightning charged',
          ),
          const SizedBox(height: 8),
          GlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                StatTile(
                  icon: Icons.bolt_rounded,
                  value: '${app.lifetimeLightning}',
                  label: 'Lightning\nearned',
                  color: Palette.gold,
                ),
                StatTile(
                  icon: Icons.task_alt_rounded,
                  value: '${app.trialsCompleted}',
                  label: 'Trials\ncleared',
                  color: Palette.success,
                ),
                StatTile(
                  icon: Icons.local_fire_department_rounded,
                  value: '${app.currentStreak}',
                  label: 'Current\nstreak',
                  color: const Color(0xFFE0703C),
                ),
                StatTile(
                  icon: Icons.emoji_events_rounded,
                  value: '${app.bestStreak}',
                  label: 'Best\nstreak',
                  color: Palette.storm,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                StatTile(
                  icon: Icons.workspace_premium_rounded,
                  value: '${app.perfectDays}',
                  label: 'Perfect\ndays',
                  color: Palette.gold,
                ),
                StatTile(
                  icon: Icons.event_available_rounded,
                  value: '${app.activeDays}',
                  label: 'Active\ndays',
                  color: Palette.storm,
                ),
                StatTile(
                  icon: Icons.temple_hindu_rounded,
                  value: '${app.restorationPercent}%',
                  label: 'Olympus\nrestored',
                  color: const Color(0xFF7B5BD6),
                ),
                StatTile(
                  icon: Icons.auto_awesome,
                  value: '${app.pantheon.length}',
                  label: 'Gods\nawakened',
                  color: const Color(0xFF16A0B8),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(
            title: 'Last 14 days',
            subtitle: 'Trials completed each day.',
          ),
          _BarChart(values: app.recentTrialCounts(14)),
          const SizedBox(height: 20),
          const SectionHeader(
            title: 'Where your effort goes',
            subtitle: 'Completed trials by domain.',
          ),
          _CategoryBreakdown(totals: app.categoryTotals()),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Activity calendar',
            subtitle: DayKey.monthLabel(_month),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _canGoForward
                      ? () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month + 1),
                        )
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          _ActivityCalendar(app: app, month: _month),
        ],
      ),
    );
  }

  bool get _canGoForward {
    final DateTime today = DayKey.today();
    return _month.year < today.year ||
        (_month.year == today.year && _month.month < today.month);
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final int peak = math.max(1, values.fold<int>(0, math.max));
    final DateTime today = DayKey.today();

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
      child: SizedBox(
        height: 140,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List<Widget>.generate(values.length, (int i) {
            final int value = values[i];
            final DateTime day = today.subtract(
              Duration(days: values.length - 1 - i),
            );
            final double factor = value / peak;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      value == 0 ? '' : '$value',
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Palette.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 3),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: factor),
                      duration: Duration(milliseconds: 500 + i * 25),
                      curve: Curves.easeOutCubic,
                      builder: (BuildContext context, double v, _) => Container(
                        height: math.max(4, 92 * v),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: value == 0
                                ? <Color>[
                                    Palette.marbleShade,
                                    Palette.marbleShade,
                                  ]
                                : const <Color>[Palette.storm, Palette.bolt],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${day.day}',
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 9,
                        color: Palette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.totals});

  final Map<TrialCategory, int> totals;

  @override
  Widget build(BuildContext context) {
    final int sum = totals.values.fold<int>(0, (int a, int b) => a + b);
    if (sum == 0) {
      return const EmptyState(
        icon: Icons.donut_large_rounded,
        title: 'Nothing recorded yet',
        message: 'Complete your first trial and this chart starts filling in.',
      );
    }

    return GlassCard(
      child: Column(
        children: TrialCategory.values.map((TrialCategory category) {
          final int value = totals[category] ?? 0;
          final double factor = value / sum;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: <Widget>[
                Icon(category.icon, size: 16, color: category.color),
                const SizedBox(width: 10),
                SizedBox(
                  width: 54,
                  child: Text(
                    category.label,
                    style: const TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Palette.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: factor),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (BuildContext context, double v, _) =>
                          LinearProgressIndicator(
                            value: v,
                            minHeight: 9,
                            backgroundColor: Palette.marbleShade,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              category.color,
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 30,
                  child: Text(
                    '$value',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: AppTheme.display,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Palette.deep,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActivityCalendar extends StatelessWidget {
  const _ActivityCalendar({required this.app, required this.month});

  final AppState app;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final DateTime first = DateTime(month.year, month.month);
    final int daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final int leading = first.weekday - 1;
    final DateTime today = DayKey.today();

    return GlassCard(
      child: Column(
        children: <Widget>[
          Row(
            children: DayKey.weekdayLetter
                .map(
                  (String letter) => Expanded(
                    child: Center(
                      child: Text(
                        letter,
                        style: const TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Palette.inkSoft,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leading + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (BuildContext context, int index) {
              if (index < leading) return const SizedBox.shrink();
              final int dayNumber = index - leading + 1;
              final DateTime date = DateTime(
                month.year,
                month.month,
                dayNumber,
              );
              final double intensity = app.intensityFor(date);
              final bool isToday = DayKey.of(date) == DayKey.of(today);
              final bool future = date.isAfter(today);

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: intensity == 0
                      ? Palette.marbleShade.withValues(
                          alpha: future ? 0.4 : 0.8,
                        )
                      : Color.lerp(
                          Palette.bolt.withValues(alpha: 0.35),
                          Palette.gold,
                          intensity,
                        ),
                  border: isToday
                      ? Border.all(color: Palette.deep, width: 1.8)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$dayNumber',
                  style: TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 11.5,
                    fontWeight: intensity > 0
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: intensity > 0.55 ? Palette.deep : Palette.inkSoft,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Text(
                'Less',
                style: TextStyle(
                  fontFamily: AppTheme.body,
                  fontSize: 10.5,
                  color: Palette.inkSoft,
                ),
              ),
              const SizedBox(width: 6),
              ...List<Widget>.generate(5, (int i) {
                final double t = i / 4;
                return Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i == 0
                        ? Palette.marbleShade
                        : Color.lerp(
                            Palette.bolt.withValues(alpha: 0.35),
                            Palette.gold,
                            t,
                          ),
                  ),
                );
              }),
              const SizedBox(width: 6),
              const Text(
                'More',
                style: TextStyle(
                  fontFamily: AppTheme.body,
                  fontSize: 10.5,
                  color: Palette.inkSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
