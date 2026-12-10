part of 'shell.dart';

// ==========================================================
// HOME DASHBOARD
// ==========================================================

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.onOpenFocus,
    required this.onOpenProgress,
    required this.onOpenNotes,
    required this.onOpenPlanner,
  });

  final VoidCallback onOpenFocus;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenNotes;
  final VoidCallback onOpenPlanner;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final Stream<List<Task>> _tasks =
      DbService.instance.watchTasks(appState.uid);

  late final Stream<List<CheckIn>> _checkIns =
      DbService.instance.watchCheckIns(appState.uid);

  late final Stream<List<FocusLog>> _focusLogs =
      DbService.instance.watchFocusLogs(appState.uid);

  late final Stream<List<NotificationRecord>> _notifications =
      DbService.instance.watchNotifications(appState.uid);
  DateTime _selectedDate = DateTime.now();
  DateTime? _firstTappedDate;

  void _handleCalendarDayTap(DateTime date) {
    final tappedDate = DateTime(date.year, date.month, date.day);
    final firstTap = _firstTappedDate;

    if (firstTap != null &&
        firstTap.year == tappedDate.year &&
        firstTap.month == tappedDate.month &&
        firstTap.day == tappedDate.day) {
      _firstTappedDate = null;
      setState(() => _selectedDate = tappedDate);

      showTaskSheet(
        context,
        initialDate: tappedDate,
        centered: true,
      );
      return;
    }

    _firstTappedDate = tappedDate;
    setState(() => _selectedDate = tappedDate);
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.syncInk;
    final mutedColor = context.syncSubtle;
    final warmColor = Theme.of(context).colorScheme.error;

    return StreamBuilder<List<Task>>(
      stream: _tasks,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState(
            context,
            'Unable to load your tasks.',
            snapshot.error.toString(),
          );
        }

        final allTasks = snapshot.data ?? [];
        final now = DateTime.now();
        final todayDate = DateTime(now.year, now.month, now.day);

        final dailyTasks = allTasks
            .where((task) => task.dueDate == fmtDate(_selectedDate))
            .toList()
          ..sort(_sortTasks);

        final completed = dailyTasks.where((task) => task.done).length;
        final remaining = dailyTasks.length - completed;
        final overdueTasks = allTasks.where((task) {
          if (task.done ||
              task.archivedAt != null ||
              task.deletedAt != null) {
            return false;
          }

          final date = DateTime.tryParse(task.dueDate.trim());
          if (date == null) return false;

          final taskDate = DateTime(date.year, date.month, date.day);

          // All-day tasks become overdue the day after their due date.
          if (task.isAllDay) {
            return taskDate.isBefore(todayDate);
          }

          // Use the end time when available; otherwise use the start time.
          final timeText = task.endTime.isNotEmpty
              ? task.endTime
              : task.startTime.isNotEmpty
                  ? task.startTime
                  : task.dueTime;

          if (timeText.isEmpty) {
            return taskDate.isBefore(todayDate);
          }

          final timeParts = timeText.split(':');
          if (timeParts.length != 2) {
            return taskDate.isBefore(todayDate);
          }

          final hour = int.tryParse(timeParts[0]);
          final minute = int.tryParse(timeParts[1]);

          if (hour == null ||
              minute == null ||
              hour < 0 ||
              hour > 23 ||
              minute < 0 ||
              minute > 59) {
            return taskDate.isBefore(todayDate);
          }

          final deadline = DateTime(
            date.year,
            date.month,
            date.day,
            hour,
            minute,
          );

          return deadline.isBefore(now);
        }).toList()
          ..sort(_sortTasks);

        final today = _sameDay(_selectedDate, now);

        final upcomingTasks = allTasks.where((task) {
          final date = DateTime.tryParse(task.dueDate);
          if (date == null || task.done) return false;

          final taskDate = DateTime(date.year, date.month, date.day);
          return !taskDate.isBefore(todayDate);
        }).toList()
          ..sort(_sortTasks);

        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (!isDark)
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
            if (isDark)
              Positioned.fill(
                child: Image.asset(
                  'assets/syncpace_forest_background.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            if (isDark)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x99081710),
                ),
              ),
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.spa_outlined,
                          color: context.syncAccent,
                          size: 30,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          'SyncPace',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    StreamBuilder<List<NotificationRecord>>(
                      stream: _notifications,
                      builder: (context, notificationSnapshot) {
                        final unreadCount = (notificationSnapshot.data ?? [])
                            .where((notification) => !notification.isRead)
                            .length;

                        return IconButton(
                          tooltip: 'Notification inbox',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const NotificationInboxScreen(),
                              ),
                            );
                          },
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                color: textColor,
                                size: 27,
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  right: -5,
                                  top: -5,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 17,
                                      minHeight: 17,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      unreadCount > 99
                                          ? '99+'
                                          : unreadCount.toString(),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Hello, ${appState.username.trim().isEmpty ? 'there' : appState.username.trim()}!',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                        height: 1.15,
                        letterSpacing: -0.7,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Let's make today a little more balanced.",
                  style: TextStyle(
                    color: context.syncSubtle,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                // MONTHLY CALENDAR
                const SizedBox(height: 22),
                const SizedBox(height: 10),
                _CalendarActivitySection(
                  selectedDate: _selectedDate,
                  tasks: allTasks,
                  checkInsStream: _checkIns,
                  focusLogsStream: _focusLogs,
                  onDateSelected: (date) {
                    setState(() => _selectedDate = date);
                  },
                  onDayTapped: _handleCalendarDayTap,
                ),
                const SizedBox(height: 14),

                // OVERDUE TASKS
                if (overdueTasks.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: warmColor,
                        size: 19,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'OVERDUE TASKS',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          letterSpacing: 0.5,
                          color: textColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${overdueTasks.length}',
                        style: TextStyle(
                          color: warmColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Card(
                    color: context.syncCard,
                    child: Column(
                      children: [
                        ...overdueTasks.take(3).map(
                              (task) => TaskTile(task: task),
                            ),
                        if (overdueTasks.length > 3)
                          TextButton(
                            onPressed: widget.onOpenPlanner,
                            child: const Text('View all overdue tasks'),
                          ),
                      ],
                    ),
                  ),
                ],

                // QUICK ACTIONS
                const SizedBox(height: 22),
                Text(
                  'QUICK ACTIONS',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.5,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.timer_outlined,
                      label: 'Focus Timer',
                      color: context.syncTint,
                      onTap: widget.onOpenFocus,
                    ),
                    const SizedBox(width: 8),
                    _QuickAction(
                      icon: Icons.favorite_outline,
                      label: 'Wellness',
                      color: context.syncWarmTint,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WellnessScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickAction(
                      icon: Icons.bar_chart_rounded,
                      label: 'Progress',
                      color: context.syncCard2,
                      onTap: widget.onOpenProgress,
                    ),
                  ],
                ),

                // FOR YOU TODAY
                const SizedBox(height: 22),
                Text(
                  'FOR YOU TODAY',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.5,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                _homeDailySuggestion(
                  context,
                  overdueCount: overdueTasks.length,
                  taskCount: dailyTasks.length,
                  completedCount: completed,
                  remainingCount: remaining,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _homeDailySuggestion(
    BuildContext context, {
    required int overdueCount,
    required int taskCount,
    required int completedCount,
    required int remainingCount,
  }) {
    late final String title;
    late final String message;
    late final IconData icon;

    if (overdueCount > 0) {
      title = 'Take one overdue task at a time';
      message =
          'You have $overdueCount overdue task(s). Review their deadlines and decide what needs attention first.';
      icon = Icons.event_busy_outlined;
    } else if (taskCount == 0) {
      title = 'Start with a simple plan';
      message =
          'You have no tasks scheduled for this day. Add one manageable task when you are ready.';
      icon = Icons.event_note_outlined;
    } else if (remainingCount == 0) {
      title = 'You completed your plan!';
      message =
          'You finished all $taskCount scheduled tasks. Take a well-deserved break.';
      icon = Icons.celebration_outlined;
    } else if (completedCount == 0) {
      title = 'Begin with your first priority';
      message =
          'Choose one task and give it your attention. You do not need to finish everything at once.';
      icon = Icons.flag_outlined;
    } else {
      title = 'You are making progress';
      message =
          'You have completed $completedCount of $taskCount tasks. Keep a steady pace and remember to rest.';
      icon = Icons.trending_up_rounded;
    }

    return Card(
      color: context.syncCard,
      elevation: 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: context.syncTint,
          child: Icon(icon, color: context.syncAccent),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: context.syncInk,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            message,
            style: TextStyle(
              color: context.syncSubtle,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================================
// CALENDAR WITH TASK INDICATORS
// ==========================================================

class _TaskCalendar extends StatelessWidget {
  const _TaskCalendar({
    required this.selectedDate,
    required this.tasks,
    required this.checkIns,
    required this.focusLogs,
    required this.onDateSelected,
    required this.onDayTapped,
  });

  final DateTime selectedDate;
  final List<Task> tasks;
  final List<CheckIn> checkIns;
  final List<FocusLog> focusLogs;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<DateTime> onDayTapped;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      1,
    );

    final daysInMonth = DateTime(
      selectedDate.year,
      selectedDate.month + 1,
      0,
    ).day;

    final offset = firstDay.weekday % 7;
    final totalCells = ((offset + daysInMonth + 6) ~/ 7) * 7;

    final accentColor = context.syncAccent;
    final inkColor = context.syncInk;
    final onAccentColor = _onAccentColor(context);

    return Card(
      color: context.syncCard,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () {
                    onDateSelected(
                      DateTime(
                        selectedDate.year,
                        selectedDate.month - 1,
                        1,
                      ),
                    );
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${_calendarMonths[selectedDate.month - 1]} ${selectedDate.year}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: inkColor,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () {
                    onDateSelected(
                      DateTime(
                        selectedDate.year,
                        selectedDate.month + 1,
                        1,
                      ),
                    );
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final day in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                  Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.syncSubtle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 38,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
              ),
              itemBuilder: (context, index) {
                final day = index - offset + 1;

                if (day < 1 || day > daysInMonth) {
                  return const SizedBox();
                }

                final date = DateTime(
                  selectedDate.year,
                  selectedDate.month,
                  day,
                );

                final isSelected = _sameDay(date, selectedDate);
                final isToday = _sameDay(date, DateTime.now());
                final status = _balanceStatusForDate(
                  date,
                  tasks,
                  checkIns,
                  focusLogs,
                );

                final hasActivity = status != _BalanceStatus.none;

                final statusColor = switch (status) {
                  _BalanceStatus.needsAttention =>
                    Theme.of(context).colorScheme.error,
                  _BalanceStatus.busy => Theme.of(context).colorScheme.tertiary,
                  _BalanceStatus.balanced => accentColor,
                  _BalanceStatus.none => Colors.transparent,
                };

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onDayTapped(date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? accentColor
                          : isToday
                              ? context.syncTint
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$day',
                          style: TextStyle(
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isSelected ? onAccentColor : inkColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasActivity
                                ? isSelected
                                    ? onAccentColor
                                    : statusColor
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Daily activity',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.syncSubtle,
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

// ==========================================================
// DAILY CALENDAR ACTIVITY
// ==========================================================

enum _BalanceStatus {
  none,
  balanced,
  busy,
  needsAttention,
}

_BalanceStatus _balanceStatusForDate(
  DateTime date,
  List<Task> tasks,
  List<CheckIn> checkIns,
  List<FocusLog> focusLogs,
) {
  final dateKey = fmtDate(date);

  final dayTasks = tasks.where((task) {
    return task.dueDate == dateKey &&
        task.archivedAt == null &&
        task.deletedAt == null;
  }).toList();

  final dayCheckIns = checkIns.where((checkIn) {
    if (checkIn.createdAt <= 0) return false;

    final created = DateTime.fromMillisecondsSinceEpoch(
      checkIn.createdAt,
    );

    return _sameDay(created, date);
  }).toList();

  final dayFocusLogs = focusLogs.where((log) {
    if (!log.completed || log.sessionType != 'focus') return false;
    if (log.createdAt <= 0) return false;

    final created = DateTime.fromMillisecondsSinceEpoch(
      log.createdAt,
    );

    return _sameDay(created, date);
  }).toList();

  if (dayCheckIns.any((checkIn) => checkIn.stress >= 7)) {
    return _BalanceStatus.needsAttention;
  }

  final pendingTasks = dayTasks.where((task) => !task.done).toList();
  final pendingTaskCount = pendingTasks.length;

  final highPriorityPendingTasks =
      pendingTasks.where((task) => task.priority == 'High').length;

  final focusMinutes = dayFocusLogs.fold<int>(
    0,
    (total, log) => total + log.minutes,
  );

  final studyGoal =
      appState.studyGoalMinutes > 0 ? appState.studyGoalMinutes : 180;

  if (pendingTaskCount >= 5 || highPriorityPendingTasks >= 3) {
    return _BalanceStatus.needsAttention;
  }

  if (pendingTaskCount >= 3 ||
      highPriorityPendingTasks >= 2 ||
      focusMinutes >= studyGoal) {
    return _BalanceStatus.busy;
  }

  if (dayTasks.isNotEmpty ||
      dayCheckIns.isNotEmpty ||
      dayFocusLogs.isNotEmpty) {
    return _BalanceStatus.balanced;
  }

  return _BalanceStatus.none;
}

class _CalendarActivitySection extends StatelessWidget {
  const _CalendarActivitySection({
    required this.selectedDate,
    required this.tasks,
    required this.checkInsStream,
    required this.focusLogsStream,
    required this.onDateSelected,
    required this.onDayTapped,
  });

  final DateTime selectedDate;
  final List<Task> tasks;
  final Stream<List<CheckIn>> checkInsStream;
  final Stream<List<FocusLog>> focusLogsStream;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<DateTime> onDayTapped;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CheckIn>>(
      stream: checkInsStream,
      builder: (context, checkInSnapshot) {
        final checkIns = checkInSnapshot.data ?? [];

        return StreamBuilder<List<FocusLog>>(
          stream: focusLogsStream,
          builder: (context, focusSnapshot) {
            final focusLogs = focusSnapshot.data ?? [];

            final dateKey = fmtDate(selectedDate);

            final dayTasks = tasks.where((task) {
              return task.dueDate == dateKey &&
                  task.archivedAt == null &&
                  task.deletedAt == null;
            }).toList();

            final dayCheckIns = checkIns.where((checkIn) {
              if (checkIn.createdAt <= 0) return false;

              return _sameDay(
                DateTime.fromMillisecondsSinceEpoch(checkIn.createdAt),
                selectedDate,
              );
            }).toList()
              ..sort(
                (a, b) => b.createdAt.compareTo(a.createdAt),
              );

            final dayFocusLogs = focusLogs.where((log) {
              if (!log.completed || log.sessionType != 'focus') {
                return false;
              }

              if (log.createdAt <= 0) return false;

              return _sameDay(
                DateTime.fromMillisecondsSinceEpoch(log.createdAt),
                selectedDate,
              );
            }).toList();

            final completedTasks = dayTasks.where((task) => task.done).length;

            final focusMinutes = dayFocusLogs.fold<int>(
              0,
              (total, log) => total + log.minutes,
            );

            final status = _balanceStatusForDate(
              selectedDate,
              tasks,
              checkIns,
              focusLogs,
            );

            return Column(
              children: [
                _TaskCalendar(
                  selectedDate: selectedDate,
                  tasks: tasks,
                  checkIns: checkIns,
                  focusLogs: focusLogs,
                  onDateSelected: onDateSelected,
                  onDayTapped: onDayTapped,
                ),
                const SizedBox(height: 12),
                _DailyBalanceSummary(
                  status: status,
                  taskCount: dayTasks.length,
                  completedTasks: completedTasks,
                  focusMinutes: focusMinutes,
                  checkIn: dayCheckIns.isEmpty ? null : dayCheckIns.first,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _DailyBalanceSummary extends StatelessWidget {
  const _DailyBalanceSummary({
    required this.status,
    required this.taskCount,
    required this.completedTasks,
    required this.focusMinutes,
    required this.checkIn,
  });

  final _BalanceStatus status;
  final int taskCount;
  final int completedTasks;
  final int focusMinutes;
  final CheckIn? checkIn;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Color statusColor;
    final String title;
    final String description;
    final IconData icon;

    switch (status) {
      case _BalanceStatus.needsAttention:
        statusColor = colorScheme.error;
        title = 'Needs Attention';
        description =
            'Your workload or wellness check-in suggests today may need extra care, a lighter schedule, or more rest.';
        icon = Icons.favorite_outline;

      case _BalanceStatus.busy:
        statusColor = colorScheme.tertiary;
        title = 'Busy Day';
        description =
            'You have a full schedule. Remember to take breaks between activities.';
        icon = Icons.bolt_rounded;

      case _BalanceStatus.balanced:
        statusColor = context.syncAccent;
        title = 'Balanced Day';
        description =
            'You are making room for progress while keeping track of your wellbeing.';
        icon = Icons.spa_outlined;

      case _BalanceStatus.none:
        statusColor = context.syncSubtle;
        title = 'No Activity Yet';
        description =
            'Your day is still open. Add a task or record a wellness check-in when ready.';
        icon = Icons.calendar_today_outlined;
    }

    return Card(
      color: context.syncCard,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: statusColor.withValues(alpha: 0.14),
                  child: Icon(icon, color: statusColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY BALANCE',
                        style: TextStyle(
                          color: context.syncSubtle,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        title,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: TextStyle(
                color: context.syncSubtle,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            Divider(color: context.syncLine, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.task_alt_rounded,
                    value: '$completedTasks/$taskCount',
                    label: 'Tasks done',
                  ),
                ),
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.timer_outlined,
                    value: _focusDurationLabel(focusMinutes),
                    label: 'Focus time',
                  ),
                ),
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.favorite_outline,
                    value: checkIn == null
                        ? 'None'
                        : checkIn!.mood.isEmpty
                            ? 'Recorded'
                            : checkIn!.mood,
                    label: 'Wellness',
                  ),
                ),
              ],
            ),
            if (checkIn != null) ...[
              const SizedBox(height: 9),
              Text(
                'Latest stress level: ${checkIn!.stress}/10',
                style: TextStyle(
                  color: context.syncSubtle,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityMetric extends StatelessWidget {
  const _ActivityMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: context.syncAccent,
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.syncInk,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: context.syncSubtle,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

String _focusDurationLabel(int minutes) {
  if (minutes <= 0) return '0 min';

  final hours = minutes ~/ 60;
  final remaining = minutes % 60;

  if (hours == 0) return '$remaining min';
  if (remaining == 0) return '${hours}h';

  return '${hours}h ${remaining}m';
}

// ==========================================================
// QUICK ACTION CARD
// ==========================================================

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        color: color,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 4,
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 25,
                  color: context.syncAccent,
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.syncInk,
                  ),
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
// TASK SORTING
// ==========================================================

int _sortTasks(Task a, Task b) {
  if (a.pinned != b.pinned) {
    return a.pinned ? -1 : 1;
  }

  if (a.done != b.done) {
    return a.done ? 1 : -1;
  }

  if (a.isAllDay != b.isAllDay) {
    return a.isAllDay ? -1 : 1;
  }

  final aTime = a.startTime.isNotEmpty ? a.startTime : a.dueTime;
  final bTime = b.startTime.isNotEmpty ? b.startTime : b.dueTime;

  return aTime.compareTo(bTime);
}

// ==========================================================
// STUDY-LIFE BALANCE CARD
