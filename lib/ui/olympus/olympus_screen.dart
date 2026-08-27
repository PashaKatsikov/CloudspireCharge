import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/pantheon_catalog.dart';
import '../../state/app_state.dart';
import '../settings/settings_screen.dart';
import '../widgets/common.dart';
import '../widgets/olympus_scene.dart';
import '../widgets/portrait_avatar.dart';

class OlympusScreen extends StatelessWidget {
  const OlympusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final DayRecord today = app.todayRecord;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: <Widget>[
          _Header(lightning: app.lightning, portraitPath: app.portraitPath),
          const SizedBox(height: 14),
          _SceneCard(app: app),
          const SizedBox(height: 16),
          _TodayCard(app: app, today: today),
          const SizedBox(height: 16),
          _LaurelCard(app: app),
          const SizedBox(height: 16),
          _ZeusCard(line: app.zeusLine),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'The Sanctum',
            subtitle:
                'Spend lightning to raise Olympus. Every building wakes a god.',
            trailing: Text(
              '${app.builtStructures.length}/${PantheonCatalog.structures.length}',
              style: const TextStyle(
                fontFamily: AppTheme.display,
                fontWeight: FontWeight.w900,
                color: Palette.storm,
              ),
            ),
          ),
          ...PantheonCatalog.structures.map(
            (Structure s) => _StructureTile(app: app, structure: s),
          ),
          const SizedBox(height: 20),
          const SectionHeader(
            title: 'Pantheon',
            subtitle: 'Awakened gods bless every trial you finish.',
          ),
          _PantheonGrid(app: app),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.lightning, required this.portraitPath});

  final int lightning;
  final String? portraitPath;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Image.asset(
            Art.logo,
            height: 62,
            alignment: Alignment.centerLeft,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
        PortraitAvatar(
          path: portraitPath,
          size: 40,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChangeNotifierProvider<AppState>.value(
                value: context.read<AppState>(),
                child: const SettingsScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        LightningPill(amount: lightning),
        const SizedBox(width: 8),
        _RoundIconButton(
          icon: Icons.settings_rounded,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChangeNotifierProvider<AppState>.value(
                value: context.read<AppState>(),
                child: const SettingsScreen(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.8),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, size: 20, color: Palette.deep),
        ),
      ),
    );
  }
}

class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final Structure? next = app.nextStructure;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Palette.storm.withValues(alpha: 0.24),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: <Widget>[
            AspectRatio(
              aspectRatio: 1.05,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  OlympusSceneView(
                    restoration: app.restoration,
                    builtCount: app.builtStructures.length,
                    totalStructures: PantheonCatalog.structures.length,
                    boltsLit: app.todayRecord.doneTrials,
                    animate: !app.settings.reducedMotion,
                  ),
                  Positioned(
                    left: 14,
                    top: 12,
                    child: _SceneBadge(
                      label: 'Restoration',
                      value: '${app.restorationPercent}%',
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 12,
                    child: _SceneBadge(
                      label: 'Streak',
                      value: '${app.currentStreak}d',
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              color: Colors.white.withValues(alpha: 0.88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          next == null
                              ? 'Olympus is whole again'
                              : 'Next: ${next.name}',
                          style: const TextStyle(
                            fontFamily: AppTheme.display,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Palette.deep,
                          ),
                        ),
                      ),
                      if (next != null)
                        Text(
                          '${app.lightning}/${next.cost}',
                          style: const TextStyle(
                            fontFamily: AppTheme.display,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Palette.storm,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ThinProgress(
                    value: next == null
                        ? 1
                        : (app.lightning / next.cost).clamp(0.0, 1.0),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SceneBadge extends StatelessWidget {
  const _SceneBadge({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Palette.deep.withValues(alpha: 0.42),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: Palette.goldLight),
            const SizedBox(width: 5),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontFamily: AppTheme.body,
                  fontSize: 8.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Color(0xCCFFFFFF),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThinProgress extends StatelessWidget {
  const _ThinProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: <Widget>[
          Container(height: 9, color: Palette.marbleShade),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              height: 9,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Palette.bolt, Palette.goldLight],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LaurelCard extends StatelessWidget {
  const _LaurelCard({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final int active = app.weekActiveDays;
    final bool claimed = app.laurelClaimedThisWeek;
    final bool ready = app.laurelReady;

    return GlassCard(
      tint: claimed || ready ? const Color(0xFFFFF4D9) : null,
      borderColor: claimed || ready ? Palette.goldLight : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Image.asset(
            Art.wreath,
            height: 64,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            color: claimed || ready
                ? null
                : Palette.storm.withValues(alpha: 0.35),
            colorBlendMode: claimed || ready ? null : BlendMode.saturation,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'LAUREL CIRCLE',
                  style: TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  claimed
                      ? 'Nike crowned this week.'
                      : ready
                      ? 'Five active days. Claim the wreath.'
                      : '$active of $kLaurelDaysNeeded active days this week.',
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  claimed
                      ? 'The next circle opens on Monday.'
                      : 'Finish trials or habits on $kLaurelDaysNeeded days and Nike pays +$kLaurelGift lightning.',
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12.5,
                    height: 1.35,
                    color: Palette.inkSoft,
                  ),
                ),
                if (ready) ...<Widget>[
                  const SizedBox(height: 12),
                  OlympusButton(
                    label: 'Accept the laurel',
                    icon: Icons.emoji_events_rounded,
                    onPressed: () {
                      final int delta = app.claimLaurel();
                      showLightningToast(
                        context,
                        delta,
                        note: 'Nike counted your week. +$delta lightning.',
                      );
                    },
                  ),
                ],
                if (!claimed && !ready) ...<Widget>[
                  const SizedBox(height: 10),
                  _ThinProgress(
                    value: (active / kLaurelDaysNeeded).clamp(0.0, 1.0),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.app, required this.today});

  final AppState app;
  final DayRecord today;

  @override
  Widget build(BuildContext context) {
    final int done = today.doneTrials;
    final int total = today.trials.length;
    return GlassCard(
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 62,
                  height: 62,
                  child: CircularProgressIndicator(
                    value: total == 0 ? 0 : done / total,
                    strokeWidth: 7,
                    backgroundColor: Palette.marbleShade,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Palette.gold,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '$done/$total',
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Palette.deep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  DayKey.pretty(app.today),
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 11.5,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  today.allTrialsDone
                      ? 'Every trial cleared'
                      : total - done == 1
                      ? 'One trial left today'
                      : '${total - done} trials left today',
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '+${today.earned} lightning earned today',
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12.5,
                    color: Palette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ZeusCard extends StatelessWidget {
  const _ZeusCard({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: const Color(0xFFEAF2FF),
      padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 96,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Opacity(
                  opacity: 0.5,
                  child: Image.asset(
                    Art.rays,
                    height: 168,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Image.asset(
                  Art.zeus,
                  height: 148,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'ZEUS, KEEPER OF ORDER',
                  style: TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Palette.storm,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  line,
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 13.5,
                    height: 1.45,
                    color: Palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StructureTile extends StatelessWidget {
  const _StructureTile({required this.app, required this.structure});

  final AppState app;
  final Structure structure;

  @override
  Widget build(BuildContext context) {
    final bool built = app.builtStructures.contains(structure.id);
    final bool unlocked = app.isUnlockedForBuild(structure);
    final bool affordable = app.canAfford(structure);
    final Deity? deity = PantheonCatalog.deity(structure.deityId);

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      tint: built ? const Color(0xFFFFF6DF) : null,
      borderColor: built ? Palette.goldLight : null,
      onTap: built || !unlocked
          ? null
          : () {
              final Deity? awakened = app.build(structure);
              if (awakened == null) {
                showLightningToast(
                  context,
                  0,
                  note: 'Not enough lightning yet.',
                );
                return;
              }
              _showAwakening(context, awakened, structure);
            },
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: built
                    ? const <Color>[Color(0xFFFFE9AE), Palette.gold]
                    : <Color>[
                        Palette.marbleShade,
                        Palette.marbleShade.withValues(alpha: 0.6),
                      ],
              ),
            ),
            child: Icon(
              unlocked || built ? structure.icon : Icons.lock_rounded,
              color: built ? Palette.deep : Palette.inkSoft,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  structure.name,
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  built
                      ? '${deity?.name ?? 'A god'} watches over it'
                      : unlocked
                      ? structure.description
                      : 'Finish the previous building first',
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12,
                    height: 1.35,
                    color: Palette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (built)
            const Icon(Icons.verified_rounded, color: Palette.gold, size: 24)
          else
            Opacity(
              opacity: unlocked && affordable ? 1 : 0.5,
              child: LightningPill(amount: structure.cost, compact: true),
            ),
        ],
      ),
    );
  }

  void _showAwakening(BuildContext context, Deity deity, Structure structure) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Opacity(
                  opacity: 0.35,
                  child: Image.asset(
                    Art.throneHall,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.45),
                        Colors.white.withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 120,
                      height: 108,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Opacity(
                            opacity: 0.85,
                            child: Image.asset(
                              Art.rays,
                              height: 150,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: <Color>[
                                  deity.color.withValues(alpha: 0.9),
                                  deity.color.withValues(alpha: 0.5),
                                ],
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: deity.color.withValues(alpha: 0.5),
                                  blurRadius: 30,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              deity.icon,
                              size: 38,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${structure.name} raised',
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 12.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Palette.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${deity.name} awakens',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: AppTheme.display,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: Palette.deep,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      deity.blessingText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 13.5,
                        height: 1.45,
                        color: Palette.ink,
                      ),
                    ),
                    const SizedBox(height: 22),
                    OlympusButton(
                      label: 'Glory to Olympus',
                      expanded: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PantheonGrid extends StatelessWidget {
  const _PantheonGrid({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: PantheonCatalog.deities.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (BuildContext context, int index) {
        final Deity deity = PantheonCatalog.deities[index];
        final bool unlocked = app.unlockedDeities.contains(deity.id);
        return GestureDetector(
          onTap: () => _showDeity(context, deity, unlocked),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: unlocked
                        ? <Color>[
                            deity.color.withValues(alpha: 0.95),
                            deity.color.withValues(alpha: 0.55),
                          ]
                        : <Color>[
                            const Color(0xFFCBD8E8),
                            const Color(0xFFE3ECF7),
                          ],
                  ),
                  border: Border.all(
                    color: unlocked
                        ? Palette.goldLight
                        : Colors.white.withValues(alpha: 0.8),
                    width: 1.4,
                  ),
                  boxShadow: unlocked
                      ? <BoxShadow>[
                          BoxShadow(
                            color: deity.color.withValues(alpha: 0.45),
                            blurRadius: 16,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  unlocked ? deity.icon : Icons.lock_rounded,
                  color: unlocked ? Colors.white : Palette.inkSoft,
                  size: 24,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                unlocked ? deity.name : '???',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: unlocked ? Palette.deep : Palette.inkSoft,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeity(BuildContext context, Deity deity, bool unlocked) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: BoundedContent(
          maxWidth: 420,
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unlocked
                        ? deity.color.withValues(alpha: 0.85)
                        : Palette.marbleShade,
                  ),
                  child: Icon(
                    unlocked ? deity.icon : Icons.lock_rounded,
                    color: unlocked ? Colors.white : Palette.inkSoft,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  unlocked ? deity.name : 'Sleeping god',
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unlocked ? deity.domain : 'Raise more of Olympus to awaken',
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12.5,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Palette.goldLight.withValues(alpha: 0.28),
                  ),
                  child: Text(
                    unlocked ? deity.blessingText : 'Blessing unknown',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: Palette.deep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
