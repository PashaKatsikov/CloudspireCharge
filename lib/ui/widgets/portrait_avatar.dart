import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/palette.dart';

/// Circular sanctum portrait, or a marble placeholder if none is set.
class PortraitAvatar extends StatelessWidget {
  const PortraitAvatar({
    super.key,
    required this.path,
    this.size = 56,
    this.onTap,
    this.showEditBadge = false,
  });

  final String? path;
  final double size;
  final VoidCallback? onTap;
  final bool showEditBadge;

  /// Zoom past the circle so photo margins and the ring never leave a gap.
  static const double _fillScale = 1.28;

  @override
  Widget build(BuildContext context) {
    final double ring = size > 48 ? 2.4 : 2;
    final Widget face = path == null
        ? Icon(Icons.person_rounded, size: size * 0.46, color: Palette.storm)
        : ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: Transform.scale(
                scale: _fillScale,
                child: Image.file(
                  File(path!),
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.person_rounded,
                    size: size * 0.46,
                    color: Palette.storm,
                  ),
                ),
              ),
            ),
          );

    final Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: path == null
            ? const LinearGradient(
                colors: <Color>[Color(0xFFFFE9AE), Palette.goldLight],
              )
            : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Palette.storm.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (path != null) const ColoredBox(color: Palette.deep),
          face,
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: ring),
              ),
            ),
          ),
        ],
      ),
    );

    final Widget stacked = showEditBadge
        ? SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                circle,
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: size * 0.34,
                    height: size * 0.34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.storm,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: size * 0.16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          )
        : circle;

    if (onTap == null) return stacked;
    return GestureDetector(onTap: onTap, child: stacked);
  }
}
