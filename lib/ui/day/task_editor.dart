import 'package:flutter/material.dart';

import '../../core/day_key.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

Future<void> openTaskEditor(
  BuildContext context,
  AppState app, {
  required String dayKey,
  PlanTask? task,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _TaskEditor(app: app, dayKey: dayKey, task: task),
    ),
  );
}

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({required this.app, required this.dayKey, this.task});

  final AppState app;
  final String dayKey;
  final PlanTask? task;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  late final TextEditingController _title = TextEditingController(
    text: widget.task?.title ?? '',
  );
  late int? _minutes = widget.task?.minutesOfDay;
  late bool _reminder = widget.task?.reminder ?? false;

  bool get _editing => widget.task != null;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (_minutes ?? 12 * 60) ~/ 60,
        minute: (_minutes ?? 12 * 60) % 60,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _minutes = picked.hour * 60 + picked.minute);
  }

  void _save() {
    final String title = _title.text.trim();
    if (title.isEmpty) return;
    if (_editing) {
      widget.app.updateTask(
        widget.task!.id,
        title: title,
        minutesOfDay: _minutes,
        clearTime: _minutes == null,
        reminder: _reminder,
      );
    } else {
      widget.app.addTask(
        title: title,
        dayKey: widget.dayKey,
        minutesOfDay: _minutes,
        reminder: _reminder,
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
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
              _editing
                  ? 'Edit plan'
                  : 'Plan for ${DayKey.pretty(DayKey.parse(widget.dayKey))}',
              style: const TextStyle(
                fontFamily: AppTheme.display,
                fontSize: 18,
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
                hintText: 'What needs to happen?',
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _minutes != null,
              activeThumbColor: Palette.gold,
              title: const Text(
                'Set a time',
                style: TextStyle(
                  fontFamily: AppTheme.body,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Palette.ink,
                ),
              ),
              subtitle: Text(
                _minutes == null
                    ? 'Anytime today'
                    : DayKey.clockLabel(_minutes!),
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
                  setState(() {
                    _minutes = null;
                    _reminder = false;
                  });
                }
              },
            ),
            if (_minutes != null) ...<Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded, size: 16),
                  label: const Text('Change time'),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _reminder,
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
                subtitle: const Text(
                  'A local notification, no internet needed.',
                  style: TextStyle(
                    fontFamily: AppTheme.body,
                    fontSize: 12,
                    color: Palette.inkSoft,
                  ),
                ),
                onChanged: (bool value) => setState(() => _reminder = value),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (_editing) ...<Widget>[
                  IconButton(
                    onPressed: () {
                      widget.app.removeTask(widget.task!.id);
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
                    label: _editing ? 'Save' : 'Add to plan',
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
    );
  }
}
