import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../day/day_screen.dart';
import '../olympus/olympus_screen.dart';
import '../oracle/oracle_screen.dart';
import '../stats/stats_screen.dart';
import '../trials/trials_screen.dart';
import '../widgets/common.dart';
import '../widgets/sky_backdrop.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      context.read<AppState>().flush();
      return;
    }
    // Coming back after midnight must hand out a fresh set of trials.
    context.read<AppState>().refreshDay();
  }

  @override
  Widget build(BuildContext context) {
    final bool reducedMotion = context.select<AppState, bool>(
      (AppState s) => s.settings.reducedMotion,
    );

    return Scaffold(
      backgroundColor: Palette.skyHaze,
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: SkyBackdrop(animate: !reducedMotion)),
          Positioned.fill(
            child: BoundedContent(
              child: IndexedStack(
                index: _index,
                children: const <Widget>[
                  OlympusScreen(),
                  TrialsScreen(),
                  DayScreen(),
                  OracleScreen(),
                  StatsScreen(),
                ],
              ),
            ),
          ),
          // Positioned explicitly (rather than via Scaffold.bottomNavigationBar)
          // so its placement never depends on the Scaffold's own bottom-slot
          // layout pass, which has shown inconsistent results on some devices.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BoundedContent(
              child: _OlympusNavBar(
                index: _index,
                onChanged: (int next) => setState(() => _index = next),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _OlympusNavBar extends StatelessWidget {
  const _OlympusNavBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(
      Icons.temple_hindu_outlined,
      Icons.temple_hindu_rounded,
      'Olympus',
    ),
    _NavItem(Icons.bolt_outlined, Icons.bolt_rounded, 'Trials'),
    _NavItem(Icons.checklist_rtl_outlined, Icons.checklist_rtl_rounded, 'Day'),
    _NavItem(Icons.auto_awesome_outlined, Icons.auto_awesome, 'Oracle'),
    _NavItem(Icons.insights_outlined, Icons.insights_rounded, 'Stats'),
  ];

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset > 0 ? 10 : 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.88),
                  Colors.white.withValues(alpha: 0.72),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Palette.storm.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: List<Widget>.generate(_items.length, (int i) {
                final bool active = i == index;
                final _NavItem item = _items[i];
                return Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: active
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  Color(0xFFFFE9AE),
                                  Palette.goldLight,
                                ],
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            active ? item.activeIcon : item.icon,
                            size: 21,
                            color: active ? Palette.deep : Palette.inkSoft,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontFamily: AppTheme.body,
                              fontSize: 10,
                              fontWeight: active
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: active ? Palette.deep : Palette.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
