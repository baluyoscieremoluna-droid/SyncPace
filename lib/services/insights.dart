/// lib/services/insights.dart
///
/// Pure Dart calculations for SyncPace weekly and monthly reports.
/// This file does not access Firebase, Flutter widgets, or Couchbase Lite.

class InsightTask {
  const InsightTask({
    required this.date,
    required this.completed,
  });

  /// The task's planned/due date.
  final DateTime date;
  final bool completed;
}

class InsightFocusSession {
  const InsightFocusSession({
    required this.date,
    required this.minutes,
  });

  final DateTime date;
  final int minutes;
}

class InsightCheckIn {
  const InsightCheckIn({
    required this.date,
    this.stress,
    this.mood,
  });

  final DateTime date;
  final int? stress;
  final String? mood;
}

class WeeklyInsights {
  const WeeklyInsights({
    required this.startDate,
    required this.endDate,
    required this.plannedTasks,
    required this.completedTasks,
    required this.focusMinutes,
    required this.averageStress,
    required this.checkInCount,
    required this.moodSummary,
    required this.suggestions,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int plannedTasks;
  final int completedTasks;
  final int focusMinutes;
  final double? averageStress;
  final int checkInCount;
  final String moodSummary;
  final List<String> suggestions;

  int get remainingTasks => plannedTasks - completedTasks;

  double get completionRate =>
      plannedTasks == 0 ? 0 : completedTasks / plannedTasks;
}

class MonthlyInsights {
  const MonthlyInsights({
    required this.month,
    required this.plannedTasks,
    required this.completedTasks,
    required this.focusMinutes,
    required this.averageStress,
    required this.checkInCount,
    required this.weeklyFocusMinutes,
    required this.bestProductivePeriod,
    required this.previousMonthTaskDifference,
    required this.moodSummary,
    required this.suggestions,
  });

  /// First day of the reported calendar month.
  final DateTime month;

  final int plannedTasks;
  final int completedTasks;
  final int focusMinutes;
  final double? averageStress;
  final int checkInCount;

  /// Focus minutes grouped into calendar-month weeks.
  /// Keys are "Week 1", "Week 2", etc.
  final Map<String, int> weeklyFocusMinutes;

  final String bestProductivePeriod;

  /// Current month's completed tasks minus previous month's completed tasks.
  final int previousMonthTaskDifference;

  final String moodSummary;
  final List<String> suggestions;

  int get remainingTasks => plannedTasks - completedTasks;

  double get completionRate =>
      plannedTasks == 0 ? 0 : completedTasks / plannedTasks;

  String get previousMonthComparison {
    final difference = previousMonthTaskDifference;

    if (difference > 0) {
      return '+$difference tasks vs last month';
    }

    if (difference < 0) {
      return '$difference tasks vs last month';
    }

    return 'Same number of completed tasks as last month';
  }
}

DateTime _dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}

bool _isBetween(
  DateTime date,
  DateTime start,
  DateTime end,
) {
  final day = _dateOnly(date);
  return !day.isBefore(start) && !day.isAfter(end);
}

double? _averageStress(List<InsightCheckIn> checkIns) {
  final values =
      checkIns.map((checkIn) => checkIn.stress).whereType<int>().toList();

  if (values.isEmpty) return null;

  return values.reduce((a, b) => a + b) / values.length;
}

String _moodSummary(List<InsightCheckIn> checkIns) {
  final moods = checkIns
      .map((checkIn) => checkIn.mood?.trim())
      .whereType<String>()
      .where((mood) => mood.isNotEmpty)
      .toList();

  if (moods.isEmpty) {
    return 'No mood entries were recorded during this period.';
  }

  final counts = <String, int>{};

  for (final mood in moods) {
    final key = mood.toLowerCase();
    counts[key] = (counts[key] ?? 0) + 1;
  }

  final mostCommon = counts.entries.reduce(
    (a, b) => a.value >= b.value ? a : b,
  );

  return 'Your most frequently recorded mood was '
      '${mostCommon.key} (${mostCommon.value} '
      '${mostCommon.value == 1 ? 'entry' : 'entries'}).';
}

List<String> _buildSuggestions({
  required int plannedTasks,
  required int completedTasks,
  required int focusMinutes,
  required double? averageStress,
  required int checkInCount,
  required String periodLabel,
}) {
  final suggestions = <String>[];

  if (plannedTasks == 0) {
    suggestions.add(
      'Start by adding a few realistic tasks with clear deadlines.',
    );
  } else if (completedTasks < plannedTasks) {
    suggestions.add(
      'Break unfinished tasks into smaller steps and choose '
      'one manageable task to work on next.',
    );
  } else {
    suggestions.add(
      'You completed all your planned tasks. Keep setting '
      'realistic goals instead of overloading your schedule.',
    );
  }

  if (focusMinutes == 0) {
    suggestions.add(
      'Try a short focus session to build a consistent study routine.',
    );
  } else if (focusMinutes < 300) {
    suggestions.add(
      'Consider adding a few short, distraction-free focus sessions '
      'throughout the $periodLabel.',
    );
  } else {
    suggestions.add(
      'You recorded substantial focus time. Remember to include '
      'breaks between study sessions.',
    );
  }

  if (averageStress != null && averageStress >= 7) {
    suggestions.add(
      'Your recorded stress average is high. Consider reducing '
      'your workload where possible and making time to rest.',
    );
  } else if (checkInCount == 0) {
    suggestions.add(
      'Record a wellness check-in occasionally so you can reflect '
      'on how you are feeling.',
    );
  } else {
    suggestions.add(
      'Continue checking in with yourself and noticing how your '
      'study routine affects your well-being.',
    );
  }

  return suggestions;
}

/// Calculates a rolling seven-calendar-day report ending on [now].
///
/// The range includes today and the six preceding calendar days.
WeeklyInsights calculateWeeklyInsights({
  required DateTime now,
  required List<InsightTask> tasks,
  required List<InsightFocusSession> focusSessions,
  required List<InsightCheckIn> checkIns,
}) {
  final end = _dateOnly(now);
  final start = end.subtract(const Duration(days: 6));

  final periodTasks =
      tasks.where((task) => _isBetween(task.date, start, end)).toList();

  final periodFocus = focusSessions
      .where((session) => _isBetween(session.date, start, end))
      .toList();

  final periodCheckIns = checkIns
      .where((checkIn) => _isBetween(checkIn.date, start, end))
      .toList();

  final completed = periodTasks.where((task) => task.completed).length;
  final focusMinutes = periodFocus.fold<int>(
    0,
    (total, session) => total + session.minutes,
  );

  final stress = _averageStress(periodCheckIns);

  return WeeklyInsights(
    startDate: start,
    endDate: end,
    plannedTasks: periodTasks.length,
    completedTasks: completed,
    focusMinutes: focusMinutes,
    averageStress: stress,
    checkInCount: periodCheckIns.length,
    moodSummary: _moodSummary(periodCheckIns),
    suggestions: _buildSuggestions(
      plannedTasks: periodTasks.length,
      completedTasks: completed,
      focusMinutes: focusMinutes,
      averageStress: stress,
      checkInCount: periodCheckIns.length,
      periodLabel: 'week',
    ),
  );
}

/// Calculates a report for the complete calendar month containing [month].
///
/// The previous month's completed-task count is used for comparison.
/// Future months are not restricted here; the dashboard should prevent
/// navigation beyond the current month.
MonthlyInsights calculateMonthlyInsights({
  required DateTime month,
  required List<InsightTask> tasks,
  required List<InsightFocusSession> focusSessions,
  required List<InsightCheckIn> checkIns,
}) {
  final firstDay = DateTime(month.year, month.month);
  final nextMonth = DateTime(month.year, month.month + 1);
  final lastDay = nextMonth.subtract(const Duration(days: 1));

  // Count tasks across the complete selected calendar month.
  final monthTasks =
      tasks.where((task) => _isBetween(task.date, firstDay, lastDay)).toList();

  final completed = monthTasks.where((task) => task.completed).length;

  // Compare completed tasks against the complete previous calendar month.
  final previousMonthStart = DateTime(month.year, month.month - 1);
  final previousMonthLastDay = firstDay.subtract(const Duration(days: 1));

  final previousCompleted = tasks
      .where(
        (task) => _isBetween(
          task.date,
          previousMonthStart,
          previousMonthLastDay,
        ),
      )
      .where((task) => task.completed)
      .length;
  final monthFocus = focusSessions
      .where((session) => _isBetween(session.date, firstDay, lastDay))
      .toList();

  final monthCheckIns = checkIns
      .where((checkIn) => _isBetween(checkIn.date, firstDay, lastDay))
      .toList();

  // Group focus sessions into Monday-to-Sunday calendar weeks.
  final leadingDays = firstDay.weekday - 1;
  final daysInMonth = lastDay.day;
  final numberOfWeeks = (leadingDays + daysInMonth + 6) ~/ 7;

  final focusByWeek = <String, int>{
    for (var week = 1; week <= numberOfWeeks; week++) 'Week $week': 0,
  };

  for (final session in monthFocus) {
    final weekNumber = ((session.date.day + leadingDays - 1) ~/ 7) + 1;

    final key = 'Week $weekNumber';
    focusByWeek[key] = (focusByWeek[key] ?? 0) + session.minutes;
  }

  final bestWeek = focusByWeek.entries.reduce(
    (a, b) => a.value >= b.value ? a : b,
  );

  final focusMinutes = monthFocus.fold<int>(
    0,
    (total, session) => total + session.minutes,
  );

  final stress = _averageStress(monthCheckIns);

  return MonthlyInsights(
    month: firstDay,
    plannedTasks: monthTasks.length,
    completedTasks: completed,
    focusMinutes: focusMinutes,
    averageStress: stress,
    checkInCount: monthCheckIns.length,
    weeklyFocusMinutes: Map.unmodifiable(focusByWeek),
    bestProductivePeriod: bestWeek.value == 0
        ? 'No focus sessions recorded'
        : '${bestWeek.key} (${bestWeek.value} minutes)',
    previousMonthTaskDifference: completed - previousCompleted,
    moodSummary: _moodSummary(monthCheckIns),
    suggestions: _buildSuggestions(
      plannedTasks: monthTasks.length,
      completedTasks: completed,
      focusMinutes: focusMinutes,
      averageStress: stress,
      checkInCount: monthCheckIns.length,
      periodLabel: 'month',
    ),
  );
}
