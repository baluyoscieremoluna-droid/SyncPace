part of 'shell.dart';

class _AutoAdjustShortcut extends StatelessWidget {
  const _AutoAdjustShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.syncCard,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.syncAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: context.syncAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-adjust',
                      style: TextStyle(
                        color: context.syncInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Find a better time for your scheduled tasks',
                      style: TextStyle(
                        color: context.syncSubtle,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.syncSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoAdjustScreen extends StatefulWidget {
  const _AutoAdjustScreen({
    required this.tasks,
    required this.dailyLimitMinutes,
  });

  final List<Task> tasks;
  final int dailyLimitMinutes;

  @override
  State<_AutoAdjustScreen> createState() => _AutoAdjustScreenState();
}

class _AutoAdjustScreenState extends State<_AutoAdjustScreen> {
  DateTime _selectedDate = DateTime.now();
  _AutoAdjustResult? _result;
  bool _applying = false;

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  int? _minutesFromTime(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;

    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return hour * 60 + minute;
  }

  String _timeLabel(int minutes) {
    final hour = (minutes ~/ 60).toString().padLeft(2, '0');
    final minute = (minutes % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  int _priorityRank(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return 0;
      case 'medium':
        return 1;
      case 'low':
        return 2;
      default:
        return 1;
    }
  }

  bool _overlaps(_AutoAdjustSlot a, _AutoAdjustSlot b) {
    return a.start < b.end && b.start < a.end;
  }

  _AutoAdjustResult _analyze() {
    final dayTasks = widget.tasks.where((task) {
      return task.dueDate == _dateKey(_selectedDate) &&
          task.archivedAt == null &&
          task.deletedAt == null &&
          !task.done;
    }).toList();

    debugPrint('===== AUTO ADJUST TASK CHECK =====');
debugPrint('Selected date: ${_dateKey(_selectedDate)}');

for (final task in widget.tasks) {
  debugPrint(
    'Task: ${task.title} | '
    'Date: ${task.dueDate} | '
    'Pinned: ${task.pinned} | '
    'Done: ${task.done} | '
    'All day: ${task.isAllDay} | '
    'Start: ${task.startTime} | '
    'End: ${task.endTime} | '
    'Archived: ${task.archivedAt} | '
    'Deleted: ${task.deletedAt}',
  );
}

    final scheduled = <_AutoAdjustSlot>[];

    for (final task in dayTasks) {
      if (task.isAllDay) continue;

      final start = _minutesFromTime(task.startTime);
      final end = _minutesFromTime(task.endTime);

      if (start == null || end == null || end <= start) continue;

      scheduled.add(
        _AutoAdjustSlot(task: task, start: start, end: end),
      );
    }

    if (scheduled.isEmpty) {
      return _AutoAdjustResult(
        proposals: const [],
        scheduledCount: 0,
        workloadMinutes: 0,
        overloaded: false,
        unresolvedCount: 0,
      );
    }

    final workload = scheduled.fold<int>(
      0,
      (total, slot) => total + slot.end - slot.start,
    );

    final slots = scheduled
      ..sort((a, b) {
        final priority = _priorityRank(a.task.priority)
            .compareTo(_priorityRank(b.task.priority));
        if (priority != 0) return priority;
        return a.start.compareTo(b.start);
      });

    final originalOverlaps = <String>{};

    for (var i = 0; i < slots.length; i++) {
      for (var j = i + 1; j < slots.length; j++) {
        if (_overlaps(slots[i], slots[j])) {
          originalOverlaps.add(slots[i].task.id);
          originalOverlaps.add(slots[j].task.id);
        }
      }
    }

    final proposals = <_AutoAdjustProposal>[];

    // Move lower-priority conflicting tasks first.
    final movable = slots.where((slot) {
      return originalOverlaps.contains(slot.task.id) &&
          !slot.task.pinned &&
          slot.task.repeat == 'Never';
    }).toList()
      ..sort((a, b) {
        final priority = _priorityRank(b.task.priority)
            .compareTo(_priorityRank(a.task.priority));
        if (priority != 0) return priority;
        return b.start.compareTo(a.start);
      });

    for (final original in movable) {
      final index = slots.indexWhere(
        (slot) => slot.task.id == original.task.id,
      );
      if (index < 0) continue;

      final current = slots[index];
      final hasConflict = slots.any(
        (other) =>
            other.task.id != current.task.id && _overlaps(current, other),
      );

      if (!hasConflict) continue;

      slots.removeAt(index);

      final duration = current.end - current.start;
      int? newStart;

      // Search outward from the original time in 15-minute increments.
      // The search can extend earlier or later across the selected day.
      for (var offset = 15; offset <= 1440; offset += 15) {
        final earlier = current.start - offset;

        if (earlier >= 0) {
          final candidate = _AutoAdjustSlot(
            task: current.task,
            start: earlier,
            end: earlier + duration,
          );

          if (!slots.any((other) => _overlaps(candidate, other))) {
            newStart = earlier;
            break;
          }
        }

        final later = current.start + offset;

        if (later + duration <= 1440) {
          final candidate = _AutoAdjustSlot(
            task: current.task,
            start: later,
            end: later + duration,
          );

          if (!slots.any((other) => _overlaps(candidate, other))) {
            newStart = later;
            break;
          }
        }
      }

      if (newStart == null) {
        slots.add(current);
      } else {
        slots.add(
          _AutoAdjustSlot(
            task: current.task,
            start: newStart,
            end: newStart + duration,
          ),
        );

        if (newStart != current.start) {
          proposals.add(
            _AutoAdjustProposal(
              task: current.task,
              oldStart: current.start,
              oldEnd: current.end,
              newStart: newStart,
              newEnd: newStart + duration,
            ),
          );
        }
      }
    }

    proposals.sort((a, b) => a.newStart.compareTo(b.newStart));
    var unresolved = 0;
    final finalSlots = [...slots];

    for (var i = 0; i < finalSlots.length; i++) {
      for (var j = i + 1; j < finalSlots.length; j++) {
        if (_overlaps(finalSlots[i], finalSlots[j])) {
          unresolved++;
        }
      }
    }

    proposals.sort((a, b) => a.newStart.compareTo(b.newStart));

    return _AutoAdjustResult(
      proposals: proposals,
      scheduledCount: scheduled.length,
      workloadMinutes: workload,
      overloaded: workload > widget.dailyLimitMinutes,
      unresolvedCount: unresolved,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = picked;
      _result = null;
    });
  }

  void _runAnalysis() {
    setState(() => _result = _analyze());
  }

  Future<void> _applyChanges() async {
    final result = _result;
    if (result == null || result.proposals.isEmpty || _applying) return;

    setState(() => _applying = true);

    try {
      for (final proposal in result.proposals) {
        final task = proposal.task;

        await DbService.instance.saveTask(
          id: task.id,
          uid: appState.uid,
          title: task.title,
          subject: task.subject,
          dueDate: task.dueDate,
          dueTime: _timeLabel(proposal.newStart),
          priority: task.priority,
          reminder: task.reminder,
          done: task.done,
          description: task.description,
          isAllDay: task.isAllDay,
          startTime: _timeLabel(proposal.newStart),
          endTime: _timeLabel(proposal.newEnd),
          repeat: task.repeat,
          subtasks: task.subtasks,
          color: task.color,
          pinned: task.pinned,
          reminderMinutesBefore: task.reminderMinutesBefore,
          reminderMinutesBeforeList: task.reminderIntervals,
        );
      }

      if (!mounted) return;

      setState(() {
        _applying = false;
        _result = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your schedule has been adjusted.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _applying = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not finish applying changes: $error'),
        ),
      );
    }
  }

  String _durationLabel(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;

    if (hours == 0) return '${remainder}m';
    if (remainder == 0) return '${hours}h';
    return '${hours}h ${remainder}m';
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return Scaffold(
      backgroundColor: context.syncCard2,
      appBar: AppBar(
        title: const Text('Auto-adjust'),
        backgroundColor: context.syncCard2,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Make room for a better-balanced day.',
            style: TextStyle(
              color: context.syncInk,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Weâ€™ll check for overlapping tasks and your daily study limit. '
            'Suggested changes stay on the selected date.',
            style: TextStyle(
              color: context.syncSubtle,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Material(
            color: context.syncCard,
            borderRadius: BorderRadius.circular(16),
            child: ListTile(
              onTap: _pickDate,
              leading: Icon(
                Icons.calendar_month_rounded,
                color: context.syncAccent,
              ),
              title: Text(
                'Schedule date',
                style: TextStyle(
                  color: context.syncSubtle,
                  fontSize: 12,
                ),
              ),
              subtitle: Text(
                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                style: TextStyle(
                  color: context.syncInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: Icon(
                Icons.edit_calendar_rounded,
                color: context.syncSubtle,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _applying ? null : _runAnalysis,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Analyze this day'),
              style: FilledButton.styleFrom(
                backgroundColor: context.syncAccent,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 22),
            _AutoAdjustInfoCard(
              title: 'Analysis',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AutoAdjustMetric(
                    label: 'Scheduled tasks',
                    value: '${result.scheduledCount}',
                  ),
                  _AutoAdjustMetric(
                    label: 'Scheduled workload',
                    value: _durationLabel(result.workloadMinutes),
                  ),
                  _AutoAdjustMetric(
                    label: 'Daily study limit',
                    value: _durationLabel(widget.dailyLimitMinutes),
                  ),
                  if (result.overloaded) ...[
                    const SizedBox(height: 10),
                    Text(
                      'This day exceeds your saved daily study limit. '
                      'Changing time slots alone cannot reduce the total '
                      'workload.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _AutoAdjustInfoCard(
              title: 'Suggested changes',
              child: result.proposals.isEmpty
                  ? Text(
                      result.scheduledCount == 0
                          ? 'No tasks with explicit start and end times were found for this date.'
                          : 'No safe same-day time changes were found. '
                              'Your existing schedule has been left unchanged.',
                      style: TextStyle(
                        color: context.syncSubtle,
                        height: 1.4,
                      ),
                    )
                  : Column(
                      children: [
                        for (final proposal in result.proposals)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  proposal.task.title,
                                  style: TextStyle(
                                    color: context.syncInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Text(
                                      '${_timeLabel(proposal.oldStart)}â€“${_timeLabel(proposal.oldEnd)}',
                                      style: TextStyle(
                                        color: context.syncSubtle,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: context.syncAccent,
                                    ),
                                    const SizedBox(width: 9),
                                    Text(
                                      '${_timeLabel(proposal.newStart)}â€“${_timeLabel(proposal.newEnd)}',
                                      style: TextStyle(
                                        color: context.syncAccent,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        if (result.unresolvedCount > 0)
                          Text(
                            'Some overlaps remain because no safe available slot was found for every task.',
                            style: TextStyle(
                              color: context.syncSubtle,
                              height: 1.4,
                            ),
                          ),
                      ],
                    ),
            ),
            if (result.proposals.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _applying ? null : _applyChanges,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.syncAccent,
                    foregroundColor: Colors.white,
                  ),
                  child: _applying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Apply Changes'),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed:
                      _applying ? null : () => setState(() => _result = null),
                  child: const Text('Cancel suggestions'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AutoAdjustInfoCard extends StatelessWidget {
  const _AutoAdjustInfoCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.syncCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.syncInk,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _AutoAdjustMetric extends StatelessWidget {
  const _AutoAdjustMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: context.syncSubtle),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: context.syncInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoAdjustSlot {
  const _AutoAdjustSlot({
    required this.task,
    required this.start,
    required this.end,
  });

  final Task task;
  final int start;
  final int end;
}

class _AutoAdjustProposal {
  const _AutoAdjustProposal({
    required this.task,
    required this.oldStart,
    required this.oldEnd,
    required this.newStart,
    required this.newEnd,
  });

  final Task task;
  final int oldStart;
  final int oldEnd;
  final int newStart;
  final int newEnd;
}

class _AutoAdjustResult {
  const _AutoAdjustResult({
    required this.proposals,
    required this.scheduledCount,
    required this.workloadMinutes,
    required this.overloaded,
    required this.unresolvedCount,
  });

  final List<_AutoAdjustProposal> proposals;
  final int scheduledCount;
  final int workloadMinutes;
  final bool overloaded;
  final int unresolvedCount;
}

