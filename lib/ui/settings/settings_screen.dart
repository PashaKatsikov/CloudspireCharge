import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/day_key.dart';
import '../../core/links.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../web/web_page.dart';
import '../widgets/common.dart';
import '../widgets/sky_backdrop.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final AppSettings settings = app.settings;

    return Scaffold(
      backgroundColor: Palette.skyHaze,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Settings')),
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: SkyBackdrop(animate: !settings.reducedMotion)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 70, 16, 40),
              children: <Widget>[
                const SectionHeader(
                  title: 'Reminders',
                  subtitle:
                      'Scheduled on the device. No account, no server, no '
                      'internet needed.',
                ),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Column(
                    children: <Widget>[
                      _SwitchRow(
                        title: 'Enable notifications',
                        subtitle: settings.notificationsEnabled
                            ? 'Olympus may call on you'
                            : 'All reminders are off',
                        value: settings.notificationsEnabled,
                        onChanged: (bool value) async {
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          if (value) {
                            final bool granted = await app
                                .enableNotifications();
                            if (!granted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Notification permission was declined.',
                                  ),
                                ),
                              );
                            }
                          } else {
                            await app.disableNotifications();
                          }
                        },
                      ),
                      if (settings.notificationsEnabled) ...<Widget>[
                        const Divider(height: 1),
                        _SwitchRow(
                          title: 'Morning call',
                          subtitle:
                              'Your trials at ${DayKey.clockLabel(settings.morningMinutes)}',
                          value: settings.morningReminder,
                          onChanged: (bool value) {
                            settings.morningReminder = value;
                            app.updateSettings(settings);
                          },
                          onTapSubtitle: () => _pickTime(
                            context,
                            app,
                            settings.morningMinutes,
                            (int minutes) {
                              settings.morningMinutes = minutes;
                              app.updateSettings(settings);
                            },
                          ),
                        ),
                        const Divider(height: 1),
                        _SwitchRow(
                          title: 'Evening review',
                          subtitle:
                              'Streak check at ${DayKey.clockLabel(settings.eveningMinutes)}',
                          value: settings.eveningReminder,
                          onChanged: (bool value) {
                            settings.eveningReminder = value;
                            app.updateSettings(settings);
                          },
                          onTapSubtitle: () => _pickTime(
                            context,
                            app,
                            settings.eveningMinutes,
                            (int minutes) {
                              settings.eveningMinutes = minutes;
                              app.updateSettings(settings);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Gameplay',
                  subtitle: 'Tune the daily rhythm to your life.',
                ),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Trials per day',
                        style: TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Palette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Applies from tomorrow, or immediately if today has room.',
                        style: const TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 12,
                          color: Palette.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: List<Widget>.generate(5, (int i) {
                          final int count = i + 3;
                          final bool active = settings.trialsPerDay == count;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                settings.trialsPerDay = count;
                                app.updateSettings(settings);
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: active
                                      ? Palette.goldLight
                                      : Colors.white.withValues(alpha: 0.75),
                                  border: Border.all(
                                    color: active
                                        ? Palette.gold
                                        : Palette.marbleShade,
                                  ),
                                ),
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    fontFamily: AppTheme.display,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: active
                                        ? Palette.deep
                                        : Palette.inkSoft,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      const Divider(height: 20),
                      _SwitchRow(
                        title: 'Reduced motion',
                        subtitle: 'Stops drifting clouds and flickering bolts',
                        value: settings.reducedMotion,
                        onChanged: (bool value) {
                          settings.reducedMotion = value;
                          app.updateSettings(settings);
                        },
                        dense: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Home screen widget',
                  subtitle:
                      'Long-press your home screen, choose Widgets and pick '
                      'Cloudspire Charge.',
                ),
                GlassCard(
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'The widget shows today\'s trials, your streak and '
                          'stored lightning.',
                          style: TextStyle(
                            fontFamily: AppTheme.body,
                            fontSize: 13,
                            height: 1.4,
                            color: Palette.inkSoft,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OlympusButton(
                        label: 'Refresh',
                        icon: Icons.refresh_rounded,
                        tone: OlympusButtonTone.quiet,
                        onPressed: () async {
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          await app.pushWidget();
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Widget updated.')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Legal & help'),
                GlassCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      _LinkRow(
                        icon: Icons.privacy_tip_rounded,
                        title: 'Privacy Policy',
                        subtitle: 'How your data is handled',
                        onTap: () => _openWeb(
                          context,
                          'Privacy Policy',
                          Links.privacyPolicy,
                        ),
                      ),
                      const Divider(height: 1),
                      _LinkRow(
                        icon: Icons.support_agent_rounded,
                        title: 'Support',
                        subtitle: 'Questions, bugs and feedback',
                        onTap: () =>
                            _openWeb(context, 'Support', Links.support),
                      ),
                      const Divider(height: 1),
                      _LinkRow(
                        icon: Icons.mail_outline_rounded,
                        title: 'Email us',
                        subtitle: Links.supportEmail,
                        onTap: () async {
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          await Clipboard.setData(
                            const ClipboardData(text: Links.supportEmail),
                          );
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Email address copied.'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'About'),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              Art.icon,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Cloudspire Charge',
                                  style: TextStyle(
                                    fontFamily: AppTheme.display,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Palette.deep,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Version 1.0.0  •  com.cloudspire.chargegame',
                                  style: TextStyle(
                                    fontFamily: AppTheme.body,
                                    fontSize: 11.5,
                                    color: Palette.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'All progress is stored on this device only. Nothing '
                        'is uploaded, and the game runs without an internet '
                        'connection.',
                        style: TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 12.5,
                          height: 1.45,
                          color: Palette.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GlassCard(
                  tint: const Color(0xFFFDEEEA),
                  borderColor: const Color(0xFFF2BFB4),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Reset all progress',
                              style: TextStyle(
                                fontFamily: AppTheme.display,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Palette.danger,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Olympus falls back into the clouds. This cannot '
                              'be undone.',
                              style: TextStyle(
                                fontFamily: AppTheme.body,
                                fontSize: 12,
                                height: 1.35,
                                color: Palette.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      OlympusButton(
                        label: 'Reset',
                        tone: OlympusButtonTone.quiet,
                        onPressed: () => _confirmReset(context, app),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _pickTime(
    BuildContext context,
    AppState app,
    int current,
    ValueChanged<int> onPicked,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    onPicked(picked.hour * 60 + picked.minute);
  }

  static void _openWeb(BuildContext context, String title, String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WebPage(title: title, url: url),
      ),
    );
  }

  static Future<void> _confirmReset(BuildContext context, AppState app) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Reset everything?'),
        content: const Text(
          'Trials, habits, plans, lightning and every building will be lost.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Palette.danger),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await app.resetEverything();
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTapSubtitle,
    this.dense = false,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTapSubtitle;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 0 : 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: GestureDetector(
              onTap: onTapSubtitle,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Palette.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: AppTheme.body,
                      fontSize: 12,
                      color: onTapSubtitle != null
                          ? Palette.storm
                          : Palette.inkSoft,
                      decoration: onTapSubtitle != null
                          ? TextDecoration.underline
                          : null,
                      decorationColor: Palette.storm,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: Palette.gold,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Palette.storm.withValues(alpha: 0.12),
        ),
        child: Icon(icon, size: 19, color: Palette.storm),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: AppTheme.body,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Palette.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontFamily: AppTheme.body,
          fontSize: 12,
          color: Palette.inkSoft,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Palette.inkSoft),
    );
  }
}
