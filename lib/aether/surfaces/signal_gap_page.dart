import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../ui/widgets/sky_backdrop.dart';
import '../currents/nimbus_probe.dart';

class SignalGapPage extends StatefulWidget {
  const SignalGapPage({
    super.key,
    required this.probe,
    required this.retryBuilder,
  });

  final NimbusProbe probe;
  final WidgetBuilder retryBuilder;

  @override
  State<SignalGapPage> createState() => _SignalGapPageState();
}

class _SignalGapPageState extends State<SignalGapPage> {
  bool _checking = false;
  bool _stillOffline = false;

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

  Future<void> _retry() async {
    if (_checking) return;
    HapticFeedback.lightImpact();
    setState(() {
      _checking = true;
      _stillOffline = false;
    });
    bool online = false;
    try {
      online = await widget.probe.canReachNetwork();
    } catch (_) {
      online = false;
    }
    if (!mounted) return;
    if (online) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: widget.retryBuilder));
      return;
    }
    setState(() {
      _checking = false;
      _stillOffline = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final bool landscape = media.orientation == Orientation.landscape;
    final double width = landscape
        ? (media.size.width * 0.40).clamp(300.0, 520.0)
        : (media.size.width * 0.70).clamp(260.0, 420.0);
    final Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'NO INTERNET CONNECTION',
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
          'Check your connection and try again',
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
        _RetryButton(
          width: width,
          height: landscape ? 70 : 74,
          busy: _checking,
          onTap: _retry,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: _stillOffline
              ? const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'No connection yet',
                    style: TextStyle(
                      fontFamily: AppTheme.body,
                      color: Palette.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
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
            alignment: landscape ? Alignment.center : const Alignment(0, 0.16),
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

class _RetryButton extends StatelessWidget {
  const _RetryButton({
    required this.width,
    required this.height,
    required this.busy,
    required this.onTap,
  });

  final double width;
  final double height;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          gradient: const LinearGradient(
            colors: <Color>[Palette.goldLight, Palette.gold],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: Palette.goldDeep, width: 2.4),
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
            borderRadius: BorderRadius.circular(34),
            onTap: busy ? null : onTap,
            child: Center(
              child: busy
                  ? const SizedBox.square(
                      dimension: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        color: Palette.deep,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.refresh_rounded,
                          color: Palette.deep,
                          size: 28,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Retry',
                          style: TextStyle(
                            fontFamily: AppTheme.display,
                            color: Palette.deep,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
