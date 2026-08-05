import 'package:flutter/material.dart';

import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

Future<void> openHabitEditor(
  BuildContext context,
  AppState app, {
  Habit? habit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _HabitEditor(app: app, habit: habit),
    ),
  );
}

class _HabitEditor extends StatefulWidget {
  const _HabitEditor({required this.app, this.habit});

  final AppState app;
  final Habit? habit;

  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  late final TextEditingController _title = TextEditingController(
    text: widget.habit?.title ?? '',
  );
  late int _icon = widget.habit?.iconIndex ?? 0;
  late int _color = widget.habit?.colorIndex ?? 0;
  late final Set<int> _days =
      widget.habit?.weekdays.toSet() ?? <int>{1, 2, 3, 4, 5, 6, 7};
  late int? _reminder = widget.habit?.reminderMinutes;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _editing => widget.habit != null;

  void _save() {
    final String title = _title.text.trim();
    if (title.isEmpty) return;
    if (_editing) {
      widget.app.updateHabit(
        widget.habit!.id,
        title: title,
        iconIndex: _icon,
        colorIndex: _color,
        weekdays: _days,
        reminderMinutes: _reminder,
        clearReminder: _reminder == null,
      );
    } else {
      widget.app.addHabit(
        title: title,
        iconIndex: _icon,
        colorIndex: _color,
        weekdays: _days,
        reminderMinutes: _reminder,
      );
    }
    Navigator.of(context).pop();
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (_reminder ?? 9 * 60) ~/ 60,
        minute: (_reminder ?? 9 * 60) % 60,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _reminder = picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Palette.marbleShade,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _editing ? 'Edit habit' : 'New habit',
                style: const TextStyle(
                  fontFamily: AppTheme.display,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Palette.deep,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                autofocus: !_editing,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Drink water, read, stretch...',
                ),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Symbol'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List<Widget>.generate(HabitStyle.icons.length, (
                  int i,
                ) {
                  final bool active = i == _icon;
                  return GestureDetector(
                    onTap: () => setState(() => _icon = i),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        color: active
                            ? HabitStyle.color(_color).withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.8),
                        border: Border.all(
                          color: active
                              ? HabitStyle.color(_color)
                              : Palette.marbleShade,
                          width: active ? 1.8 : 1,
                        ),
                      ),
                      child: Icon(
                        HabitStyle.icons[i],
                        size: 20,
                        color: active
                            ? HabitStyle.color(_color)
                            : Palette.inkSoft,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Colour'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: List<Widget>.generate(HabitStyle.colors.length, (
                  int i,
                ) {
                  final bool active = i == _color;
                  return GestureDetector(
                    onTap: () => setState(() => _color = i),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: HabitStyle.colors[i],
                        border: Border.all(
                          color: active ? Palette.deep : Colors.white,
                          width: active ? 2.4 : 1.4,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Repeat on'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List<Widget>.generate(7, (int i) {
                  final int weekday = i + 1;
                  final bool active = _days.contains(weekday);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (active) {
                        if (_days.length > 1) _days.remove(weekday);
                      } else {
                        _days.add(weekday);
                      }
                    }),
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? Palette.goldLight
                            : Colors.white.withValues(alpha: 0.8),
                        border: Border.all(
                          color: active ? Palette.gold : Palette.marbleShade,
                        ),
                      ),
                      child: Text(
                        DayKey.weekdayLetter[i],
                        style: TextStyle(
                          fontFamily: AppTheme.body,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: active ? Palette.deep : Palette.inkSoft,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _reminder != null,
                activeThumbColor: Palette.gold,
                title: const Text(
                  'Remind me',
                  style: TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Palette.ink,
                  ),
                ),
                subtitle: Text(
                  _reminder == null
                      ? 'No reminder'
                      : DayKey.clockLabel(_reminder!),
                  style: const TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12,
                    color: Palette.inkSoft,
                  ),
                ),
                onChanged: (bool value) {
                  if (value) {
                    _pickTime();
                  } else {
                    setState(() => _reminder = null);
                  }
                },
              ),
              if (_reminder != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: const Text('Change time'),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  if (_editing) ...<Widget>[
                    IconButton(
                      onPressed: () {
                        widget.app.removeHabit(widget.habit!.id);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Palette.danger,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OlympusButton(
                      label: _editing ? 'Save habit' : 'Add habit',
                      icon: Icons.check_rounded,
                      expanded: true,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: AppTheme.body,
        fontSize: 11,
        letterSpacing: 1.3,
        fontWeight: FontWeight.w800,
        color: Palette.inkSoft,
      ),
    );
  }
}
