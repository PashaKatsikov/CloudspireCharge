import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/art.dart';
import '../../core/build_stamp.dart';
import '../../core/day_key.dart';
import '../../core/links.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/portrait_store.dart';
import '../../state/app_state.dart';
import '../web/web_page.dart';
import '../widgets/common.dart';
import '../widgets/portrait_avatar.dart';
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
            child: BoundedContent(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 70, 16, 40),
                children: <Widget>[
                  const SectionHeader(
                    title: 'Sanctum portrait',
                    subtitle: 'A face for the mountain you are raising.',
                  ),
                  GlassCard(
                    child: Row(
                      children: <Widget>[
                        PortraitAvatar(
                          path: app.portraitPath,
                          size: 72,
                          showEditBadge: true,
                          onTap: () => _editPortrait(context, app),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Your likeness',
                                style: TextStyle(
                                  fontFamily: AppTheme.display,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Palette.deep,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                app.portraitPath == null
                                    ? 'Take a photo or choose one from your library.'
                                    : 'Tap to replace or remove this portrait.',
                                style: const TextStyle(
                                  fontFamily: AppTheme.body,
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: Palette.inkSoft,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OlympusButton(
                                label: app.portraitPath == null
                                    ? 'Add photo'
                                    : 'Change',
                                icon: Icons.camera_alt_rounded,
                                tone: OlympusButtonTone.quiet,
                                onPressed: () => _editPortrait(context, app),
                              ),
                            ],
                          ),
                        ),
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
                          subtitle:
                              'Stops drifting clouds and flickering bolts',
                          value: settings.reducedMotion,
                          onChanged: (bool value) {
                            settings.reducedMotion = value;
                            app.updateSettings(settings);
                          },
                          dense: true,
                        ),
                        const Divider(height: 20),
                        _SwitchRow(
                          title: 'Dawn summons',
                          subtitle: settings.dawnReminder
                              ? 'Each day at ${DayKey.clockLabel(settings.dawnMinutes)}'
                              : 'A daily reminder to charge Olympus',
                          value: settings.dawnReminder,
                          onChanged: (bool value) async {
                            if (value) {
                              final bool ok = await app.enableDawnReminder();
                              if (!ok && context.mounted) {
                                showLightningToast(
                                  context,
                                  0,
                                  note:
                                      'Allow notifications to hear the dawn summons.',
                                );
                              }
                            } else {
                              await app.disableDawnReminder();
                            }
                          },
                          dense: true,
                        ),
                        if (settings.dawnReminder) ...<Widget>[
                          const SizedBox(height: 8),
                          OlympusButton(
                            label:
                                'Change time · ${DayKey.clockLabel(settings.dawnMinutes)}',
                            icon: Icons.schedule_rounded,
                            tone: OlympusButtonTone.quiet,
                            onPressed: () => _pickDawnTime(context, app),
                          ),
                        ],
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
                                    '${BuildStamp.label}  •  com.cloudspire.chargegame',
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
                          'Trials, habits and your portrait stay on this device. '
                          'We measure whether you found Cloudspire Charge on your '
                          'own or through a campaign so we can keep the mountain '
                          'worth climbing.',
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
          ),
        ],
      ),
    );
  }

  static Future<void> _pickDawnTime(BuildContext context, AppState app) async {
    final TimeOfDay initial = TimeOfDay(
      hour: app.settings.dawnMinutes ~/ 60,
      minute: app.settings.dawnMinutes % 60,
    );
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    await app.setDawnMinutes(picked.hour * 60 + picked.minute);
  }

  static Future<void> _editPortrait(BuildContext context, AppState app) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'Sanctum portrait',
                  style: TextStyle(
                    fontFamily: AppTheme.display,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Palette.deep,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kept only on this device.',
                  style: TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 14),
                _LinkRow(
                  icon: Icons.photo_camera_rounded,
                  title: 'Take a photo',
                  subtitle: 'Use the camera',
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await app.setPortrait(PortraitSource.camera);
                  },
                ),
                const Divider(height: 1),
                _LinkRow(
                  icon: Icons.photo_library_rounded,
                  title: 'Choose from library',
                  subtitle: 'Pick an existing picture',
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await app.setPortrait(PortraitSource.gallery);
                  },
                ),
                if (app.portraitPath != null) ...<Widget>[
                  const Divider(height: 1),
                  _LinkRow(
                    icon: Icons.delete_outline_rounded,
                    title: 'Remove portrait',
                    subtitle: 'Return to the marble seal',
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await app.clearPortrait();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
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
    this.dense = false,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 0 : 4),
      child: Row(
        children: <Widget>[
          Expanded(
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
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12,
                    color: Palette.inkSoft,
                  ),
                ),
              ],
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
