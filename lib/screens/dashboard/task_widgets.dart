part of 'shell.dart';

// ==========================================================
// TASK TILE
// ==========================================================

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    this.showDate = false,
  });

  final Task task;
  final bool showDate;

  Color _priorityColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    switch (task.priority) {
      case 'High':
        return scheme.error;
      case 'Low':
        return context.syncAccent;
      default:
        return scheme.tertiary;
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text(
          'Are you sure you want to delete "${task.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _archiveTask(BuildContext context) async {
    try {
      await DbService.instance.archiveTask(
        uid: appState.uid,
        taskId: task.id,
      );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task moved to Archived.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not archive task: $error')),
      );
    }
  }

  Future<void> _changeDone(
    BuildContext context,
    bool done,
  ) async {
    try {
      // DbService now handles reminder synchronization.
      await DbService.instance.setTaskDone(uid: appState.uid, id: task.id, done: done);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update task: $error'),
          ),
        );
      }
    }
  }

  Future<void> _toggleSubtask(
    BuildContext context,
    int index,
    bool checked,
  ) async {
    final updated = List<String>.from(task.subtasks);

    if (index < 0 || index >= updated.length) return;

    final current = updated[index];
    final title = current.startsWith('[x] ') ? current.substring(4) : current;

    updated[index] = checked ? '[x] $title' : title;

    try {
      await DbService.instance.saveTask(
        id: task.id,
        uid: appState.uid,
        title: task.title,
        subject: task.subject,
        dueDate: task.dueDate,
        dueTime: task.dueTime,
        priority: task.priority,
        reminder: task.reminder,
        done: task.done,
        description: task.description,
        isAllDay: task.isAllDay,
        startTime: task.startTime,
        endTime: task.endTime,
        repeat: task.repeat,
        subtasks: updated,
        color: task.color,
        pinned: task.pinned,
        reminderMinutesBefore: task.reminderMinutesBefore,
        reminderMinutesBeforeList: task.reminderIntervals,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update subtask: $error'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (task.subject.isNotEmpty) task.subject,
      if (showDate) prettyDate(task.dueDate),
      if (task.isAllDay)
        'All day'
      else if (task.startTime.isNotEmpty)
        task.endTime.isNotEmpty
            ? '${_timeLabel(task.startTime)} – ${_timeLabel(task.endTime)}'
            : _timeLabel(task.startTime)
      else if (task.dueTime.isNotEmpty && task.dueTime != '00:00')
        _timeLabel(task.dueTime),
      if (task.repeat.isNotEmpty && task.repeat != 'Never')
        'Repeats ${task.repeat.toLowerCase()}',
    ];

    final accent =
        task.color.isNotEmpty ? _taskColor(task.color) : context.syncAccent;
    final priorityColor = _priorityColor(context);

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.onError,
        ),
      ),
      onDismissed: (_) async {
        try {
          await DbService.instance.deleteTask(uid: appState.uid, id: task.id);
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Could not delete task: $error'),
              ),
            );
          }
        }
      },
      child: Card(
        color: _cardColor(context),
        margin: const EdgeInsets.symmetric(vertical: 4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showTaskSheet(context, task: task),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 4,
                      height: 45,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Checkbox(
                      activeColor: context.syncAccent,
                      value: task.done,
                      onChanged: (value) {
                        if (value != null) {
                          _changeDone(context, value);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _textColor(context),
                                decoration: task.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (task.pinned)
                            Icon(
                              Icons.push_pin_rounded,
                              size: 16,
                              color: context.syncAccent,
                            ),
                        ],
                      ),
                      if (details.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            details.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _mutedColor(context),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      if (task.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _mutedColor(context),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (task.subtasks.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${_completedSubtasks(task.subtasks)} of ${task.subtasks.length} subtasks completed',
                            style: TextStyle(
                              color: context.syncAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ...List.generate(task.subtasks.length, (index) {
                          final item = task.subtasks[index];
                          final isDone = item.startsWith('[x] ');
                          final title = isDone ? item.substring(4) : item;

                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            activeColor: context.syncAccent,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: isDone,
                            title: Text(
                              title,
                              style: TextStyle(
                                fontSize: 12,
                                color: _mutedColor(context),
                                decoration:
                                    isDone ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                _toggleSubtask(context, index, value);
                              }
                            },
                          );
                        }),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (task.reminder)
                      Icon(
                        Icons.notifications_active_outlined,
                        size: 17,
                        color: context.syncAccent,
                      ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        task.priority,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: priorityColor,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 36,
                      child: PopupMenuButton<String>(
                        tooltip: 'Task actions',
                        padding: EdgeInsets.zero,
                        iconSize: 19,
                        onSelected: (value) {
                          if (value == 'archive') {
                            _archiveTask(context);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem<String>(
                            value: 'archive',
                            child: Row(
                              children: [
                                Icon(Icons.archive_outlined, size: 18),
                                SizedBox(width: 9),
                                Text('Archive'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================================
// ADD / EDIT TASK SHEET
// ==========================================================

Future<void> showTaskSheet(
  BuildContext context, {
  Task? task,
  DateTime? initialDate,
  bool centered = false,
}) async {
  if (centered) {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: context.syncCard,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * 0.84,
            ),
            child: _TaskForm(
              task: task,
              initialDate: initialDate,
            ),
          ),
        );
      },
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.syncCard,
    builder: (_) => _TaskForm(
      task: task,
      initialDate: initialDate,
    ),
  );
}

class _TaskForm extends StatefulWidget {
  const _TaskForm({
    this.task,
    this.initialDate,
  });

  final Task? task;
  final DateTime? initialDate;

  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final TextEditingController _title;
  late final TextEditingController _subject;
  late final TextEditingController _description;
  late final TextEditingController _subtasks;

  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  late String _priority;
  late String _repeat;
  late String _selectedColor;

  late bool _reminder;
  late bool _isAllDay;
  late bool _pinned;

  late List<int> _reminderIntervals;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final task = widget.task;

    _title = TextEditingController(text: task?.title ?? '');
    _subject = TextEditingController(text: task?.subject ?? '');
    _description = TextEditingController(
      text: task?.description ?? '',
    );

    _subtasks = TextEditingController(
      text: task?.subtasks
              .map(
                (item) => item.startsWith('[x] ') ? item.substring(4) : item,
              )
              .join('\n') ??
          '',
    );

    _date = task?.date ?? widget.initialDate ?? DateTime.now();

    _startTime = _parseTime(
          task?.startTime.isNotEmpty == true ? task!.startTime : task?.dueTime,
        ) ??
        TimeOfDay.now();

    _endTime = _parseTime(task?.endTime) ?? const TimeOfDay(hour: 0, minute: 0);

    _priority = task?.priority ?? 'Medium';
    _repeat = task?.repeat.isNotEmpty == true ? task!.repeat : 'Never';

    _selectedColor =
        task?.color.isNotEmpty == true ? task!.color : _colorToHex(syncMint);

    _reminder = task?.reminder ?? true;
    _isAllDay = task?.isAllDay ?? false;
    _pinned = task?.pinned ?? false;

    _reminderIntervals =
        task == null ? [10] : _cleanReminderIntervals(task.reminderIntervals);

    if (_reminder && _reminderIntervals.isEmpty) {
      _reminderIntervals = [10];
    }
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || !value.contains(':')) return null;

    final parts = value.split(':');
    if (parts.length != 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) => '${two(time.hour)}:${two(time.minute)}';

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      setState(() => _date = selected);
    }
  }

  Future<void> _chooseStartTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );

    if (selected != null && mounted) {
      setState(() => _startTime = selected);
    }
  }

  Future<void> _chooseEndTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _endTime.hour == 0 && _endTime.minute == 0
          ? _startTime.replacing(
              hour: (_startTime.hour + 1) % 24,
            )
          : _endTime,
    );

    if (selected != null && mounted) {
      setState(() => _endTime = selected);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _toggleReminderInterval(int minutes) {
    setState(() {
      if (_reminderIntervals.contains(minutes)) {
        _reminderIntervals.remove(minutes);
      } else {
        _reminderIntervals.add(minutes);
      }

      _reminderIntervals = _cleanReminderIntervals(_reminderIntervals);
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final subject = _subject.text.trim();
    final description = _description.text.trim();

    if (title.isEmpty) {
      _showMessage('Please enter a task title.');
      return;
    }

    if (title.length > 120) {
      _showMessage('Task title cannot exceed 120 characters.');
      return;
    }

    if (subject.length > 60) {
      _showMessage('Subject cannot exceed 60 characters.');
      return;
    }

    if (description.length > 1000) {
      _showMessage('Description cannot exceed 1,000 characters.');
      return;
    }

    if (_reminder && _reminderIntervals.isEmpty) {
      _showMessage('Select at least one reminder interval.');
      return;
    }

    if (!_isAllDay) {
      final startMinutes = _startTime.hour * 60 + _startTime.minute;
      final endMinutes = _endTime.hour * 60 + _endTime.minute;

      final hasEndTime = _endTime.hour != 0 || _endTime.minute != 0;

      if (hasEndTime && endMinutes <= startMinutes) {
        _showMessage('End time must be later than start time.');
        return;
      }
    }

    setState(() => _saving = true);

    final taskId =
        widget.task?.id ?? 'task_${DateTime.now().microsecondsSinceEpoch}';

    try {
      final newSubtasks = _subtasks.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();

      // Preserve completed states for subtasks that still exist.
      final previousSubtasks = widget.task?.subtasks ?? [];

      final subtasks = newSubtasks.map((item) {
        final previous = previousSubtasks.where((old) {
          final cleanOld = old.startsWith('[x] ') ? old.substring(4) : old;

          return cleanOld == item;
        }).firstOrNull;

        if (previous != null && previous.startsWith('[x] ')) {
          return '[x] $item';
        }

        return item;
      }).toList();

      final start = _isAllDay ? '' : _formatTime(_startTime);

      final hasEndTime = _endTime.hour != 0 || _endTime.minute != 0;

      final end = _isAllDay || !hasEndTime ? '' : _formatTime(_endTime);

      final reminders =
          _reminder ? _cleanReminderIntervals(_reminderIntervals) : <int>[];

      // DbService saves the task and synchronizes its reminders.
      await DbService.instance.saveTask(
        id: taskId,
        uid: appState.uid,
        title: _title.text.trim(),
        subject: _subject.text.trim(),
        dueDate: fmtDate(_date),
        dueTime: start.isEmpty ? '00:00' : start,
        priority: _priority,
        reminder: _reminder,
        done: widget.task?.done ?? false,
        description: _description.text.trim(),
        isAllDay: _isAllDay,
        startTime: start,
        endTime: end,
        repeat: _repeat,
        subtasks: subtasks,
        color: _selectedColor,
        pinned: _pinned,
        reminderMinutesBefore: reminders.isEmpty ? 10 : reminders.first,
        reminderMinutesBeforeList: reminders,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.task == null
                ? 'Task added successfully.'
                : 'Task updated successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _showMessage('Could not save task: $error');
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _subject.dispose();
    _description.dispose();
    _subtasks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.syncInk;
    final mutedColor = context.syncSubtle;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.task == null ? 'Add Task' : 'Edit Task',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              'Plan your work and make time for yourself.',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),
            _sectionLabel('TASK DETAILS', textColor),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Task title *',
                hintText: 'Example: Finish project proposal',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _subject,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Subject or category',
                hintText: 'Example: IT314',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.book_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add task instructions or details...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),
            _sectionLabel('DATE AND TIME', textColor),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                alignment: Alignment.centerLeft,
              ),
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(prettyDate(fmtDate(_date))),
              onPressed: _saving ? null : _chooseDate,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: context.syncAccent,
              title: Text(
                'All-day task',
                style: TextStyle(color: textColor),
              ),
              subtitle: Text(
                'This task has no specific time.',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
              value: _isAllDay,
              onChanged: _saving
                  ? null
                  : (value) {
                      setState(() => _isAllDay = value);
                    },
            ),
            if (!_isAllDay)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        'Start: ${_formatTime(_startTime)}',
                      ),
                      onPressed: _saving ? null : _chooseStartTime,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        _endTime.hour == 0 && _endTime.minute == 0
                            ? 'End: Not set'
                            : 'End: ${_formatTime(_endTime)}',
                      ),
                      onPressed: _saving ? null : _chooseEndTime,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 22),
            _sectionLabel('PRIORITY', textColor),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'Low',
                    label: Text('Low'),
                  ),
                  ButtonSegment(
                    value: 'Medium',
                    label: Text('Medium'),
                  ),
                  ButtonSegment(
                    value: 'High',
                    label: Text('High'),
                  ),
                ],
                selected: {_priority},
                onSelectionChanged: _saving
                    ? null
                    : (selection) {
                        setState(
                          () => _priority = selection.first,
                        );
                      },
              ),
            ),
            const SizedBox(height: 22),
            _sectionLabel('REPEAT', textColor),
            DropdownButtonFormField<String>(
              initialValue: _repeat,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.repeat),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Never',
                  child: Text('Does not repeat'),
                ),
                DropdownMenuItem(
                  value: 'Daily',
                  child: Text('Every day'),
                ),
                DropdownMenuItem(
                  value: 'Weekly',
                  child: Text('Every week'),
                ),
                DropdownMenuItem(
                  value: 'Monthly',
                  child: Text('Every month'),
                ),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _repeat = value);
                      }
                    },
            ),
            const SizedBox(height: 22),
            _sectionLabel('SUBTASKS', textColor),
            TextField(
              controller: _subtasks,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText:
                    'Enter one subtask per line.\n\nResearch the topic\nPrepare the slides\nReview the output',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),
            _sectionLabel('TASK COLOR', textColor),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: taskColors.map((color) {
                final hex = _colorToHex(color);
                final selected = _selectedColor == hex;

                return InkWell(
                  onTap: _saving
                      ? null
                      : () {
                          setState(() => _selectedColor = hex);
                        },
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? syncText : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check,
                            color: syncText,
                            size: 19,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: context.syncAccent,
              title: Text(
                'Pin this task',
                style: TextStyle(color: textColor),
              ),
              subtitle: Text(
                'Keep it at the top of your planner.',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
              secondary: Icon(
                Icons.notifications_active_outlined,
                color: context.syncAccent,
              ),
              value: _pinned,
              onChanged: _saving
                  ? null
                  : (value) {
                      setState(() => _pinned = value);
                    },
            ),
            const Divider(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: context.syncAccent,
              title: Text(
                'Task reminders',
                style: TextStyle(color: textColor),
              ),
              subtitle: Text(
                'Choose one or more notification times.',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
              secondary: Icon(
                Icons.push_pin_outlined,
                color: context.syncAccent,
              ),
              value: _reminder,
              onChanged: _saving
                  ? null
                  : (value) {
                      setState(() {
                        _reminder = value;

                        if (value && _reminderIntervals.isEmpty) {
                          _reminderIntervals = [10];
                        }
                      });
                    },
            ),
            if (_reminder) ...[
              const SizedBox(height: 8),
              Text(
                'REMIND ME',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: reminderOptions.map((minutes) {
                  final selected = _reminderIntervals.contains(minutes);

                  return FilterChip(
                    label: Text(_reminderLabel(minutes)),
                    selected: selected,
                    selectedColor: context.syncTint,
                    checkmarkColor: context.syncInk,
                    labelStyle: TextStyle(
                      color: context.syncInk,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: _saving
                        ? null
                        : (_) => _toggleReminderInterval(minutes),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              Text(
                'You can select multiple reminder times.',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? 'Saving...' : 'Save task',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
