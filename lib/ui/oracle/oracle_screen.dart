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

class OracleScreen extends StatelessWidget {
  const OracleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final OracleReading reading = app.oracle;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'THE ORACLE',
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
                'Delphi reads ${DayKey.pretty(app.today)}',
                style: const TextStyle(
                  fontFamily: AppTheme.body,
                  fontSize: 12.5,
                  color: Palette.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _OracleCardView(
            reading: reading,
            revealed: app.oracleRevealed,
            onReveal: app.revealOracle,
            animate: !app.settings.reducedMotion,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _LuckyTile(
                  label: 'Lucky colour',
                  value: reading.luckyColorName,
                  swatch: reading.luckyColor,
                  hidden: !app.oracleRevealed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LuckyTile(
                  label: 'Lucky number',
                  value: '${reading.luckyNumber}',
                  icon: Icons.tag_rounded,
                  hidden: !app.oracleRevealed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GaugeCard(
            title: 'Energy',
            value: reading.energy,
            icon: Icons.bolt_rounded,
            color: Palette.bolt,
            caption: _energyCaption(reading.energy),
            hidden: !app.oracleRevealed,
          ),
          const SizedBox(height: 12),
          _GaugeCard(
            title: 'Fortune',
            value: reading.luck,
            icon: Icons.auto_awesome_rounded,
            color: Palette.gold,
            caption: _luckCaption(reading.luck),
            hidden: !app.oracleRevealed,
          ),
          const SizedBox(height: 20),
          const SectionHeader(
            title: 'Words of the philosophers',
            subtitle: 'One thought to carry through the day.',
          ),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.format_quote_rounded,
                  color: Palette.gold,
                  size: 28,
                ),
                const SizedBox(height: 8),
                Text(
                  reading.quote,
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 17,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '— ${reading.quoteAuthor}',
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

  static String _energyCaption(int value) {
    if (value >= 85) return 'Storm-charged. Take on the hardest thing first.';
    if (value >= 65) return 'Steady output. Good day for long work.';
    if (value >= 45) return 'Average. Protect your focus and it will hold.';
    return 'Low tide. Choose small wins and rest without guilt.';
  }

  static String _luckCaption(int value) {
    if (value >= 85) return 'The Fates are generous. Ask for what you want.';
    if (value >= 65) return 'Favourable. A small risk is likely to land.';
    if (value >= 45) return 'Neutral. Outcomes follow effort, nothing else.';
    return 'Thin luck. Rely on preparation, not chance.';
  }
}

class _OracleCardView extends StatefulWidget {
  const _OracleCardView({
    required this.reading,
    required this.revealed,
    required this.onReveal,
    required this.animate,
  });

  final OracleReading reading;
  final bool revealed;
  final VoidCallback onReveal;
  final bool animate;

  @override
  State<_OracleCardView> createState() => _OracleCardViewState();
}

class _OracleCardViewState extends State<_OracleCardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: widget.revealed ? 1 : 0,
  );

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _reveal() {
    if (widget.revealed) return;
    widget.onReveal();
    if (widget.animate) {
      _flip.forward();
    } else {
      _flip.value = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _reveal,
      child: AnimatedBuilder(
        animation: _flip,
        builder: (BuildContext context, _) {
          final double t = Curves.easeInOutCubic.transform(_flip.value);
          final bool showFront = t >= 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(t * math.pi),
            child: showFront
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _CardFace(reading: widget.reading),
                  )
                : const _CardBack(),
          );
        },
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Palette.storm, Color(0xFF0B1F45)],
        ),
        border: Border.all(color: Palette.goldLight, width: 1.6),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Palette.storm.withValues(alpha: 0.4),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 150,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Opacity(
                  opacity: 0.4,
                  child: Image.asset(
                    Art.rays,
                    height: 250,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Image.asset(
                  Art.scroll,
                  height: 172,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'CARD OF\nTHE DAY',
                    style: TextStyle(
                      fontFamily: AppTheme.display,
                      fontSize: 20,
                      height: 1.15,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tap to let the oracle speak',
                    style: TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 12.5,
                      height: 1.35,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.reading});

  final OracleReading reading;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFFDF6), Color(0xFFE8F1FB)],
        ),
        border: Border.all(color: Palette.goldLight, width: 1.6),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Palette.storm.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFFFFE9AE), Palette.gold],
                  ),
                ),
                child: Icon(reading.cardIcon, color: Palette.deep, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'CARD OF THE DAY',
                      style: TextStyle(
                        fontFamily: AppTheme.body,
                        fontSize: 10,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w800,
                        color: Palette.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reading.cardName,
                      style: const TextStyle(
                        fontFamily: AppTheme.display,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Palette.deep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            reading.cardMeaning,
            style: const TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 14.5,
              height: 1.5,
              color: Palette.ink,
            ),
          ),
          const Spacer(),
          _FavorChip(category: reading.favoredCategory),
        ],
      ),
    );
  }
}

class _FavorChip extends StatelessWidget {
  const _FavorChip({required this.category});

  final TrialCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: category.color.withValues(alpha: 0.14),
        border: Border.all(color: category.color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.auto_awesome, size: 13, color: category.color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${category.label} trials · +1 lightning',
              style: TextStyle(
                fontFamily: AppTheme.body,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: category.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LuckyTile extends StatelessWidget {
  const _LuckyTile({
    required this.label,
    required this.value,
    required this.hidden,
    this.swatch,
    this.icon,
  });

  final String label;
  final String value;
  final bool hidden;
  final Color? swatch;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 10,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
              color: Palette.inkSoft,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              if (swatch != null)
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hidden ? Palette.marbleShade : swatch,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: (hidden ? Palette.marbleShade : swatch!)
                            .withValues(alpha: 0.5),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                )
              else if (icon != null)
                Icon(icon, size: 26, color: Palette.storm),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hidden ? '—' : value,
                  maxLines: 2,
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Palette.deep,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GaugeCard extends StatelessWidget {
  const _GaugeCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.caption,
    required this.hidden,
  });

  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final String caption;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Palette.deep,
                ),
              ),
              const Spacer(),
              Text(
                hidden ? '—' : '$value%',
                style: TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: hidden ? 0 : value / 100),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double v, _) =>
                  LinearProgressIndicator(
                    value: v,
                    minHeight: 10,
                    backgroundColor: Palette.marbleShade,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hidden ? 'Reveal the card to read this.' : caption,
            style: const TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 12.5,
              height: 1.4,
              color: Palette.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
