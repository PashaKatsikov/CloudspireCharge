import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/art.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';

/// Caps phone-proportioned layouts at a sensible width and centers them.
///
/// The whole app was designed at phone proportions. On an iPad (or any
/// window wider than a large phone) this keeps every card, grid and button
/// at the same visual size and spacing instead of stretching them edge to
/// edge, while the animated sky backdrop still bleeds to the full screen
/// behind it.
class BoundedContent extends StatelessWidget {
  const BoundedContent({super.key, required this.child, this.maxWidth = 520});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Frosted marble panel used for nearly every surface in the app.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.radius = 24,
    this.onTap,
    this.tint,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final VoidCallback? onTap;
  final Color? tint;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(radius);
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: elevated
              ? <BoxShadow>[
                  BoxShadow(
                    color: Palette.storm.withValues(alpha: 0.16),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: shape,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    (tint ?? Colors.white).withValues(alpha: 0.82),
                    (tint ?? Colors.white).withValues(alpha: 0.62),
                  ],
                ),
                border: Border.all(
                  color: borderColor ?? Colors.white.withValues(alpha: 0.85),
                  width: 1.2,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: shape,
                  splashColor: Palette.bolt.withValues(alpha: 0.12),
                  highlightColor: Palette.goldLight.withValues(alpha: 0.12),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LightningPill extends StatelessWidget {
  const LightningPill({
    super.key,
    required this.amount,
    this.compact = false,
    this.onTap,
  });

  final int amount;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 5 : 8,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF14357A), Palette.storm],
          ),
          border: Border.all(color: Palette.goldLight.withValues(alpha: 0.75)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Palette.storm.withValues(alpha: 0.3),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            LightningShard(size: compact ? 16 : 20),
            const SizedBox(width: 5),
            Text(
              '$amount',
              style: TextStyle(
                fontFamily: AppTheme.display,
                fontSize: compact ? 13 : 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The lightning crystal that stands for the game currency.
class LightningShard extends StatelessWidget {
  const LightningShard({super.key, this.size = 20, this.glow = false});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    // The sprite is a tall crystal (456 x 1168); height drives the box.
    final Widget image = Image.asset(
      Art.shard,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    if (!glow) return image;
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Palette.boltGlow.withValues(alpha: 0.5),
            blurRadius: size * 0.5,
          ),
        ],
      ),
      child: image,
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                    color: Palette.deep,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 12.5,
                      height: 1.3,
                      color: Palette.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Gold, slightly raised call to action.
class OlympusButton extends StatelessWidget {
  const OlympusButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expanded = false,
    this.tone = OlympusButtonTone.gold,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expanded;
  final OlympusButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final List<Color> colors = switch (tone) {
      OlympusButtonTone.gold => const <Color>[Color(0xFFFFDF9E), Palette.gold],
      OlympusButtonTone.storm => const <Color>[Palette.bolt, Palette.storm],
      OlympusButtonTone.quiet => <Color>[
        Colors.white.withValues(alpha: 0.9),
        const Color(0xFFDCE9F8),
      ],
    };
    final Color textColor = switch (tone) {
      OlympusButtonTone.gold => Palette.deep,
      OlympusButtonTone.storm => Colors.white,
      OlympusButtonTone.quiet => Palette.deep,
    };

    final Widget content = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
          boxShadow: enabled
              ? <BoxShadow>[
                  BoxShadow(
                    color: colors.last.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18, color: textColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: content,
      ),
    );
  }
}

enum OlympusButtonTone { gold, storm, quiet }

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = Palette.storm,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTheme.display,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Palette.deep,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.body,
            fontSize: 11,
            height: 1.25,
            color: Palette.inkSoft,
          ),
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.artwork,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Illustration shown instead of [icon] when the screen has one to spare.
  final String? artwork;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      child: Column(
        children: <Widget>[
          if (artwork != null)
            Image.asset(
              artwork!,
              height: 92,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            )
          else
            Icon(icon, size: 42, color: Palette.storm.withValues(alpha: 0.55)),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.display,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Palette.deep,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.body,
              fontSize: 13,
              height: 1.45,
              color: Palette.inkSoft,
            ),
          ),
          if (action != null) ...<Widget>[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

/// Small toast used when lightning is gained or spent.
void showLightningToast(BuildContext context, int delta, {String? note}) {
  if (delta == 0 && note == null) return;
  final bool gain = delta > 0;
  final String text =
      note ??
      (gain
          ? '+$delta lightning charged'
          : '${delta.abs()} lightning returned');
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1700),
        content: Row(
          children: <Widget>[
            if (gain)
              const LightningShard(size: 22)
            else
              const Icon(
                Icons.undo_rounded,
                color: Palette.goldLight,
                size: 18,
              ),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}
