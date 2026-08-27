import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class TrialsScreen extends StatelessWidget {
  const TrialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final List<TrialView> trials = app.todayTrials;
    final DayRecord today = app.todayRecord;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'TRIALS OF THE DAY',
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
                      DayKey.pretty(app.today),
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 12.5,
                        color: Palette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              LightningPill(amount: app.lightning),
            ],
          ),
          const SizedBox(height: 16),
          _ProgressBanner(app: app, today: today),
          if (app.oracleRevealed) ...<Widget>[
            const SizedBox(height: 12),
            _FavorBanner(reading: app.oracle),
          ],
          if (app.echoTrial != null) ...<Widget>[
            const SizedBox(height: 12),
            _EchoCard(app: app, trial: app.echoTrial!),
          ],
          const SizedBox(height: 16),
          ...trials.map(
            (TrialView trial) => _TrialCard(
              app: app,
              trial: trial,
              favored: trial.template.category == app.favoredCategory,
            ),
          ),
          const SizedBox(height: 8),
          _RerollHint(left: app.rerollsLeft),
          if (app.pantheon.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'Active blessings',
              subtitle: 'Awakened gods increase what each trial pays.',
            ),
            _BlessingList(app: app),
          ],
        ],
      ),
    );
  }
}

class _ProgressBanner extends StatelessWidget {
  const _ProgressBanner({required this.app, required this.today});

  final AppState app;
  final DayRecord today;

  @override
  Widget build(BuildContext context) {
    final int done = today.doneTrials;
    final int total = today.trials.length;
    final bool complete = today.allTrialsDone;

    return GlassCard(
      tint: complete ? const Color(0xFFFFF4D9) : null,
      borderColor: complete ? Palette.goldLight : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Image.asset(
                Art.seal,
                height: 30,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                color: complete ? null : Palette.storm.withValues(alpha: 0.35),
                colorBlendMode: complete ? null : BlendMode.saturation,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  complete
                      ? 'Perfect day. Zeus is satisfied.'
                      : 'Charged $done of $total trials',
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Palette.deep,
                  ),
                ),
              ),
              Row(
                children: List<Widget>.generate(total, (int i) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Opacity(
                      opacity: i < done ? 1 : 0.22,
                      child: const LightningShard(size: 20),
                    ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 10,
              backgroundColor: Palette.marbleShade,
              valueColor: AlwaysStoppedAnimation<Color>(
                complete ? Palette.gold : Palette.bolt,
              ),
            ),
          ),
          if (app.perfectDayBonus > 0 && !complete) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Finish them all for a +${app.perfectDayBonus} lightning bonus.',
              style: const TextStyle(
                fontFamily: AppTheme.body,
                fontSize: 12,
                color: Palette.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FavorBanner extends StatelessWidget {
  const _FavorBanner({required this.reading});

  final OracleReading reading;

  @override
  Widget build(BuildContext context) {
    final TrialCategory category = reading.favoredCategory;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      tint: category.color.withValues(alpha: 0.12),
      borderColor: category.color.withValues(alpha: 0.35),
      child: Row(
        children: <Widget>[
          Icon(reading.cardIcon, size: 22, color: category.color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${reading.cardName} favors ${category.label} today. ${reading.favorLine}',
              style: const TextStyle(
                fontFamily: AppTheme.body,
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Palette.deep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EchoCard extends StatelessWidget {
  const _EchoCard({required this.app, required this.trial});

  final AppState app;
  final TrialView trial;

  @override
  Widget build(BuildContext context) {
    final TrialTemplate template = trial.template;
    final bool done = trial.done;
    final Color accent = const Color(0xFF5C6BC0);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      tint: done ? const Color(0xFFF2FBF6) : const Color(0xFFE8ECF8),
      borderColor: done
          ? const Color(0xFF9FE0C4)
          : accent.withValues(alpha: 0.4),
      onTap: () {
        final int delta = app.toggleEcho();
        showLightningToast(context, delta);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            "YESTERDAY'S SHADOW",
            style: TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? Palette.success : Colors.transparent,
                  border: Border.all(
                    color: done
                        ? Palette.success
                        : accent.withValues(alpha: 0.55),
                    width: 2,
                  ),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : Icon(Icons.nights_stay_rounded, size: 16, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      template.title,
                      style: TextStyle(
                        fontFamily: AppTheme.display,
                        fontSize: 15.5,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: done ? Palette.inkSoft : Palette.deep,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: Palette.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Half lightning. Does not count toward a perfect day.',
                      style: TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 12.5,
                        height: 1.4,
                        color: Palette.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        _CategoryChip(category: template.category),
                        const Spacer(),
                        LightningPill(
                          amount: done
                              ? trial.entry.reward
                              : app.echoRewardFor(template),
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrialCard extends StatelessWidget {
  const _TrialCard({
    required this.app,
    required this.trial,
    required this.favored,
  });

  final AppState app;
  final TrialView trial;
  final bool favored;

  @override
  Widget build(BuildContext context) {
    final TrialTemplate template = trial.template;
    final bool done = trial.done;
    final Color accent = template.category.color;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      tint: done
          ? const Color(0xFFF2FBF6)
          : favored
          ? accent.withValues(alpha: 0.10)
          : null,
      borderColor: done
          ? const Color(0xFF9FE0C4)
          : favored
          ? accent.withValues(alpha: 0.45)
          : null,
      onTap: () {
        final int delta = app.toggleTrial(template.id);
        showLightningToast(context, delta);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? Palette.success : Colors.transparent,
              border: Border.all(
                color: done ? Palette.success : accent.withValues(alpha: 0.55),
                width: 2,
              ),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  template.title,
                  style: TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15.5,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: done ? Palette.inkSoft : Palette.deep,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  template.detail,
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12.5,
                    height: 1.4,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    _CategoryChip(
                      category: template.category,
                      favored: favored,
                    ),
                    const Spacer(),
                    if (!done && app.rerollsLeft > 0)
                      _MiniAction(
                        icon: Icons.casino_rounded,
                        tooltip: 'Swap this trial',
                        onTap: () {
                          if (app.rerollTrial(template.id)) {
                            showLightningToast(
                              context,
                              0,
                              note: 'Zeus offers a different trial.',
                            );
                          }
                        },
                      ),
                    const SizedBox(width: 8),
                    LightningPill(
                      amount: done
                          ? trial.entry.reward
                          : app.rewardFor(template),
                      compact: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, this.favored = false});

  final TrialCategory category;
  final bool favored;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: category.color.withValues(alpha: 0.14),
        border: Border.all(color: category.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(category.icon, size: 13, color: category.color),
          const SizedBox(width: 5),
          Text(
            category.label,
            style: TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: category.color,
            ),
          ),
          if (favored) ...<Widget>[
            const SizedBox(width: 4),
            Icon(Icons.auto_awesome, size: 12, color: category.color),
          ],
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.9),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 16, color: Palette.storm),
          ),
        ),
      ),
    );
  }
}

class _RerollHint extends StatelessWidget {
  const _RerollHint({required this.left});

  final int left;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        left > 0
            ? '$left trial swap${left == 1 ? '' : 's'} left today'
            : 'No swaps left. New trials arrive at midnight.',
        style: const TextStyle(
          fontFamily: AppTheme.body,
          fontSize: 12,
          color: Palette.inkSoft,
        ),
      ),
    );
  }
}

class _BlessingList extends StatelessWidget {
  const _BlessingList({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: app.pantheon.map((Deity deity) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: deity.color.withValues(alpha: 0.18),
                  ),
                  child: Icon(deity.icon, size: 16, color: deity.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 12.5,
                        height: 1.35,
                        color: Palette.inkSoft,
                      ),
                      children: <InlineSpan>[
                        TextSpan(
                          text: '${deity.name}: ',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Palette.deep,
                          ),
                        ),
                        TextSpan(text: deity.blessingText),
                      ],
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
