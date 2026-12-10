import 'package:material_ui/material_ui.dart';

import '../../db/db_service.dart';
import '../../models.dart';
import '../../services/insights.dart';
import '../../ui/sync_ui.dart';

class ProgressDashboard extends StatefulWidget {
  const ProgressDashboard({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<ProgressDashboard> createState() => _ProgressDashboardState();
}

class _ProgressDashboardState extends State<ProgressDashboard> {
  bool _showMonthly = false;
  DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  bool get _canGoForward {
    return _selectedMonth.isBefore(_currentMonth);
  }

  void _changeMonth(int amount) {
    final next = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + amount,
    );

    if (next.isAfter(_currentMonth)) return;

    setState(() {
      _selectedMonth = next;
    });
  }

  DateTime _dateFromTimestamp(int timestamp) {
    return DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  List<InsightTask> _convertTasks(List<Task> tasks) {
    return tasks
        .map(
          (task) => InsightTask(
            date: task.date,
            completed: task.done,
          ),
        )
        .toList();
  }

  List<InsightFocusSession> _convertFocusLogs(
    List<FocusLog> logs,
  ) {
    return logs
        .where((log) => log.completed && log.sessionType == 'focus')
        .map(
          (log) => InsightFocusSession(
            date: _dateFromTimestamp(log.createdAt),
            minutes: log.minutes,
          ),
        )
        .toList();
  }

  List<InsightCheckIn> _convertCheckIns(
    List<CheckIn> checkIns,
  ) {
    return checkIns
        .map(
          (checkIn) => InsightCheckIn(
            date: _dateFromTimestamp(checkIn.createdAt),
            stress: checkIn.stress,
            mood: checkIn.mood,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Task>>(
      stream: DbService.instance.watchTasks(widget.uid),
      builder: (context, taskSnapshot) {
        if (taskSnapshot.hasError) {
          return _errorMessage('Unable to load your tasks.');
        }

        if (!taskSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return StreamBuilder<List<FocusLog>>(
          stream: DbService.instance.watchFocusLogs(widget.uid),
          builder: (context, focusSnapshot) {
            if (focusSnapshot.hasError) {
              return _errorMessage('Unable to load your focus sessions.');
            }

            if (!focusSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return StreamBuilder<List<CheckIn>>(
              stream: DbService.instance.watchCheckIns(widget.uid),
              builder: (context, checkInSnapshot) {
                if (checkInSnapshot.hasError) {
                  return _errorMessage(
                    'Unable to load your wellness check-ins.',
                  );
                }

                if (!checkInSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final tasks = taskSnapshot.data!;
                final focusLogs = focusSnapshot.data!;
                final checkIns = checkInSnapshot.data!;

                final insightTasks = _convertTasks(tasks);
                final insightFocus = _convertFocusLogs(focusLogs);
                final insightCheckIns = _convertCheckIns(checkIns);

                final weekly = calculateWeeklyInsights(
                  now: DateTime.now(),
                  tasks: insightTasks,
                  focusSessions: insightFocus,
                  checkIns: insightCheckIns,
                );

                final monthly = calculateMonthlyInsights(
                  month: _selectedMonth,
                  tasks: insightTasks,
                  focusSessions: insightFocus,
                  checkIns: insightCheckIns,
                );

                return _buildDashboard(
                  context,
                  tasks: tasks,
                  weekly: weekly,
                  monthly: monthly,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDashboard(
    BuildContext context, {
    required List<Task> tasks,
    required WeeklyInsights weekly,
    required MonthlyInsights monthly,
  }) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        Text(
          'Your Progress',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'See how your study habits and well-being are developing.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        _reportSelector(context),
        const SizedBox(height: 18),
        if (_showMonthly) ...[
          _monthHeader(context),
          const SizedBox(height: 14),
          _monthlyCalendar(context, tasks),
          const SizedBox(height: 18),
          _taskSummary(
            context,
            planned: monthly.plannedTasks,
            completed: monthly.completedTasks,
            focusMinutes: monthly.focusMinutes,
          ),
          const SizedBox(height: 14),
          _focusBreakdown(
            context,
            values: monthly.weeklyFocusMinutes,
            bestPeriod: monthly.bestProductivePeriod,
          ),
          const SizedBox(height: 14),
          _wellnessSummary(
            context,
            averageStress: monthly.averageStress,
            checkInCount: monthly.checkInCount,
            moodSummary: monthly.moodSummary,
          ),
          const SizedBox(height: 14),
          _previousMonthComparison(context, monthly),
          const SizedBox(height: 14),
          _suggestions(context, monthly.suggestions),
        ] else ...[
          _periodLabel(
            context,
            '${_formatDate(weekly.startDate)} – '
            '${_formatDate(weekly.endDate)}',
          ),
          const SizedBox(height: 14),
          _taskSummary(
            context,
            planned: weekly.plannedTasks,
            completed: weekly.completedTasks,
            focusMinutes: weekly.focusMinutes,
          ),
          const SizedBox(height: 14),
          _wellnessSummary(
            context,
            averageStress: weekly.averageStress,
            checkInCount: weekly.checkInCount,
            moodSummary: weekly.moodSummary,
          ),
          const SizedBox(height: 14),
          _suggestions(context, weekly.suggestions),
        ],
        const SizedBox(height: 12),
        Text(
          'These insights are intended as a planning aid and reflection '
          'tool, not as a medical or mental health assessment.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _reportSelector(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _selectorButton(
            context,
            label: 'Weekly',
            selected: !_showMonthly,
            onTap: () => setState(() => _showMonthly = false),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _selectorButton(
            context,
            label: 'Monthly',
            selected: _showMonthly,
            onTap: () => setState(() => _showMonthly = true),
          ),
        ),
      ],
    );
  }

  Widget _selectorButton(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? context.syncTint : context.syncCard,
        foregroundColor: selected ? context.syncInk : context.syncSubtle,
        side: BorderSide(
          color: selected ? context.syncAccent : context.syncLine,
        ),
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _periodLabel(BuildContext context, String label) {
    return Text(
      'Last 7 days  •  $label',
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }

  Widget _monthHeader(BuildContext context) {
    final theme = Theme.of(context);
    final monthName = _monthName(_selectedMonth.month);

    return Row(
      children: [
        IconButton(
          onPressed: () => _changeMonth(-1),
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous month',
        ),
        Expanded(
          child: Text(
            '$monthName ${_selectedMonth.year}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          onPressed: _canGoForward ? () => _changeMonth(1) : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next month',
        ),
      ],
    );
  }

  Widget _monthlyCalendar(
    BuildContext context,
    List<Task> tasks,
  ) {
    final theme = Theme.of(context);
    final firstDay = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      1,
    );
    final daysInMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    ).day;

    // Monday is column zero.
    final leadingDays = firstDay.weekday - 1;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    final tasksByDay = <int, List<Task>>{};

    for (final task in tasks) {
      if (task.date.year == _selectedMonth.year &&
          task.date.month == _selectedMonth.month) {
        tasksByDay.putIfAbsent(task.date.day, () => []).add(task);
      }
    }

    final weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return _surfaceCard(
      context,
      child: Column(
        children: [
          Row(
            children: weekdays
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          day,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: context.syncSubtle,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 7,
              crossAxisSpacing: 4,
              childAspectRatio: 0.9,
            ),
            itemBuilder: (context, index) {
              final day = index - leadingDays + 1;

              if (day < 1 || day > daysInMonth) {
                return const SizedBox.shrink();
              }

              final dayTasks = tasksByDay[day] ?? [];
              final completed = dayTasks.where((task) => task.done).length;
              final hasTasks = dayTasks.isNotEmpty;

              final today = DateTime.now();
              final isToday = today.year == _selectedMonth.year &&
                  today.month == _selectedMonth.month &&
                  today.day == day;

              return Container(
                decoration: BoxDecoration(
                  color: isToday ? context.syncTint : context.syncCard,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      isToday ? Border.all(color: context.syncAccent) : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isToday ? FontWeight.bold : FontWeight.normal,
                        color: context.syncInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (hasTasks)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: completed == dayTasks.length
                              ? theme.colorScheme.primary
                              : theme.colorScheme.tertiary,
                        ),
                      )
                    else
                      const SizedBox(height: 5),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(context, theme.colorScheme.primary, 'All done'),
              const SizedBox(width: 18),
              _legendDot(
                context,
                theme.colorScheme.tertiary,
                'Tasks planned',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(
    BuildContext context,
    Color color,
    String label,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }

  Widget _taskSummary(
    BuildContext context, {
    required int planned,
    required int completed,
    required int focusMinutes,
  }) {
    final theme = Theme.of(context);
    final remaining = planned - completed;
    final rate = planned == 0 ? 0.0 : completed / planned;

    return _surfaceCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Task completion',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _metric(
                  context,
                  'Planned',
                  '$planned',
                  Icons.event_note_outlined,
                ),
              ),
              Expanded(
                child: _metric(
                  context,
                  'Completed',
                  '$completed',
                  Icons.check_circle_outline,
                ),
              ),
              Expanded(
                child: _metric(
                  context,
                  'Remaining',
                  '$remaining',
                  Icons.pending_actions_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: rate.clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            planned == 0
                ? 'No tasks planned for this period yet.'
                : '${(rate * 100).round()}% of planned tasks completed',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.timer_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 9),
              const Text('Total focus time'),
              const Spacer(),
              Text(
                _formatMinutes(focusMinutes),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: theme.colorScheme.primary),
        const SizedBox(height: 7),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _focusBreakdown(
    BuildContext context, {
    required Map<String, int> values,
    required String bestPeriod,
  }) {
    final theme = Theme.of(context);
    final maximum = values.values.fold<int>(
      0,
      (previous, value) => value > previous ? value : previous,
    );

    return _surfaceCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus by week',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...values.entries.map((entry) {
            final progress = maximum == 0 ? 0.0 : entry.value / maximum;

            return Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Text(
                      entry.key,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 66,
                    child: Text(
                      '${entry.value} min',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 5),
          Divider(color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 10),
          Text(
            'Most productive: $bestPeriod',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wellnessSummary(
    BuildContext context, {
    required double? averageStress,
    required int checkInCount,
    required String moodSummary,
  }) {
    final theme = Theme.of(context);

    return _surfaceCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wellness overview',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _metric(
                  context,
                  'Check-ins',
                  '$checkInCount',
                  Icons.favorite_outline,
                ),
              ),
              Expanded(
                child: _metric(
                  context,
                  'Average stress',
                  averageStress == null
                      ? '—'
                      : averageStress.toStringAsFixed(1),
                  Icons.spa_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            moodSummary,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _previousMonthComparison(
    BuildContext context,
    MonthlyInsights monthly,
  ) {
    final theme = Theme.of(context);
    final difference = monthly.previousMonthTaskDifference;

    final icon = difference > 0
        ? Icons.trending_up
        : difference < 0
            ? Icons.trending_down
            : Icons.trending_flat;

    return _surfaceCard(
      context,
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Compared with last month',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  monthly.previousMonthComparison,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestions(
    BuildContext context,
    List<String> suggestions,
  ) {
    final theme = Theme.of(context);

    return _surfaceCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 9),
              Text(
                'Suggestions for you',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...suggestions.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.key + 1}.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: theme.textTheme.bodyMedium,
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

  Widget _surfaceCard(
    BuildContext context, {
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.syncCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.syncLine.withValues(alpha: 0.5),
        ),
      ),
      child: child,
    );
  }

  Widget _errorMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  String _formatMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;

    if (hours == 0) return '$remaining min';
    if (remaining == 0) return '${hours}h';

    return '${hours}h ${remaining}m';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}';
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month - 1];
  }
}
