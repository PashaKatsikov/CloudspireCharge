import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../ui/widgets/sky_backdrop.dart';
import '../spire_orbit.dart';
import '../keep/bolt_relay.dart';
import '../keep/spire_vault.dart';

class BonusInvite extends StatefulWidget {
  const BonusInvite({
    super.key,
    required this.vault,
    required this.notifications,
    required this.nextBuilder,
    this.onTokenReady,
  });

  final SpireVault vault;
  final BoltRelay notifications;
  final WidgetBuilder nextBuilder;
  final Future<void> Function(String token)? onTokenReady;

  @override
  State<BonusInvite> createState() => _BonusInviteState();
}

class _BonusInviteState extends State<BonusInvite> {
  bool _working = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _accept() async {
    if (_working) return;
    setState(() => _working = true);
    final bool granted = await widget.notifications.askPermission();
    final String? token = widget.notifications.token;
    if (granted && token != null && token.isNotEmpty) {
      await widget.onTokenReady?.call(token);
    }
    if (!granted) await _snooze();
    _continue();
  }

  Future<void> _skip() async {
    if (_working) return;
    setState(() => _working = true);
    await _snooze();
    _continue();
  }

  Future<void> _snooze() {
    final int until =
        DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        SpireOrbit.pushSnoozeSeconds;
    return widget.vault.snoozePushInvite(until);
  }

  void _continue() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: widget.nextBuilder));
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final bool landscape = media.orientation == Orientation.landscape;
    final double width = landscape
        ? (media.size.width * 0.42).clamp(320.0, 560.0)
        : (media.size.width * 0.82).clamp(280.0, 440.0);
    final Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'ALLOW NOTIFICATIONS ABOUT BONUSES AND PROMOS',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTheme.display,
            fontSize: landscape ? 22 : 26,
            height: 1.15,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: Palette.deep,
          ),
        ),
        SizedBox(height: landscape ? 10 : 14),
        Text(
          'Stay tuned for special offers and rewards',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTheme.body,
            fontSize: landscape ? 15 : 16.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: Palette.inkSoft,
          ),
        ),
        SizedBox(height: landscape ? 22 : 28),
        _InviteButton(
          width: width,
          height: landscape ? 66 : 74,
          fontSize: landscape ? 22 : 24,
          label: 'Allow',
          emphasized: true,
          busy: _working,
          onTap: _accept,
        ),
        SizedBox(height: landscape ? 12 : 16),
        _InviteButton(
          width: width * 0.9,
          height: landscape ? 58 : 64,
          fontSize: landscape ? 20 : 22,
          label: 'Skip',
          emphasized: false,
          busy: false,
          onTap: _skip,
        ),
      ],
    );

    return Scaffold(
      backgroundColor: Palette.skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const Positioned.fill(child: SkyBackdrop(animate: true)),
          Align(
            alignment: landscape ? Alignment.center : const Alignment(0, 0.18),
            child: landscape
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: column,
                    ),
                  )
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 36),
                      child: column,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _InviteButton extends StatelessWidget {
  const _InviteButton({
    required this.width,
    required this.height,
    required this.fontSize,
    required this.label,
    required this.emphasized,
    required this.busy,
    required this.onTap,
  });

  final double width;
  final double height;
  final double fontSize;
  final String label;
  final bool emphasized;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double radius = height / 2;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            colors: emphasized
                ? const <Color>[Palette.goldLight, Palette.gold]
                : const <Color>[Color(0xFFE8F3FF), Color(0xFFC5DBF5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(
            color: emphasized ? Palette.goldDeep : Palette.storm,
            width: 2.4,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Palette.deep.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: busy ? null : onTap,
            child: Center(
              child: busy
                  ? const SizedBox.square(
                      dimension: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Palette.deep,
                      ),
                    )
                  : Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.display,
                        color: Palette.deep,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        height: 1.0,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
