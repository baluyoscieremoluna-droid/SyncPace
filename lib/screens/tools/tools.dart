import 'dart:async';
import 'package:flutter/services.dart';
import '../../ui/sync_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../services/notification_service.dart';
import '../../models.dart';

part 'focus_dashboard.dart';
// ==========================================================
// SYNCPACE COLORS
// ==========================================================

const Color _mint = Color(0xFFA8DCC5);
const Color _mintDark = Color(0xFF65B99A);
const Color _cream = Color(0xFFFFF9F0);
const Color _coral = Color(0xFFED806B);

const Color _lavender = Color(0xFF8B9ACB);

// ==========================================================
// SHARED DESIGN HELPERS
// ==========================================================

BoxDecoration _softDecoration({
  Color color = _cream,
  double radius = 22,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
  );
}

Widget _sectionTitle(
  String title, {
  String? subtitle,
  IconData? icon,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: _mintDark, size: 21),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    ],
  );
}

// ==========================================================
// FOCUS TIMER
// ==========================================================

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  // Created once. Creating the stream inside build() would restart the
  // query every time the screen redraws (every slider move, every keystroke).
  late final Stream<List<CheckIn>> _history =
      DbService.instance.watchCheckIns(appState.uid);

  String _mood = '🙂';
  int _stress = 5;
  bool _saving = false;

  final TextEditingController _note = TextEditingController();

  final Map<String, String> _moods = {
    '😄': 'Great',
    '🙂': 'Good',
    '😐': 'Okay',
    '😟': 'Low',
    '😢': 'Awful',
  };

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await DbService.instance.saveCheckIn(
        uid: appState.uid,
        mood: _mood,
        stress: _stress,
        note: _note.text.trim(),
      );

      if (!mounted) return;

      _note.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your wellness check-in has been saved.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save check-in: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _deleteCheckIn(CheckIn record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete check-in?'),
          content: const Text(
            'This wellness record will be permanently deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await DbService.instance.deleteCheckIn(uid: appState.uid, id: record.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check-in deleted.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete check-in: $error')),
      );
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellness Check-in'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            decoration: _softDecoration(),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  color: _coral,
                  size: 28,
                ),
                const SizedBox(height: 12),
                const Text(
                  'How are you feeling today?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your feelings matter. Take a moment to check in with yourself.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: _moods.entries.map((entry) {
                    return ChoiceChip(
                      label: Text('${entry.key} ${entry.value}'),
                      selected: _mood == entry.key,
                      selectedColor: _mint,
                      onSelected: (_) {
                        setState(() => _mood = entry.key);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // STRESS LEVEL
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.spa_outlined, color: _mintDark, size: 26),
                  const SizedBox(height: 10),
                  Text(
                    'Stress Level: $_stress / 10',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _stress <= 3
                        ? 'You seem to be feeling relaxed.'
                        : _stress <= 6
                            ? 'Take things one step at a time.'
                            : 'Remember to pause and give yourself a break.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Slider(
                    value: _stress.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '$_stress',
                    activeColor: _coral,
                    onChanged: (value) {
                      setState(() => _stress = value.round());
                    },
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Low stress'),
                      Text('High stress'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // PERSONAL NOTE
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What is on your mind?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Write about your day, thoughts, or worries.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _note,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Start writing here...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _coral,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _saving ? 'Saving...' : 'Save Check-in',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),

          _sectionTitle(
            'Previous Check-ins',
            subtitle: 'Look back at how you have been feeling.',
            icon: Icons.history_rounded,
          ),
          const SizedBox(height: 12),

          StreamBuilder<List<CheckIn>>(
            stream: _history,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Unable to load check-ins: ${snapshot.error}',
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final records = [...(snapshot.data ?? [])]
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

              if (records.isEmpty) {
                return Container(
                  decoration: _softDecoration(),
                  padding: const EdgeInsets.all(20),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.self_improvement_rounded,
                        size: 36,
                        color: _mintDark,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No check-ins recorded yet.',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Your wellness journey starts with one small check-in.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: records.map((record) {
                  final date = DateTime.fromMillisecondsSinceEpoch(
                    record.createdAt,
                  );

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: _mint.withValues(alpha: 0.45),
                        child: Text(
                          record.mood,
                          style: const TextStyle(fontSize: 23),
                        ),
                      ),
                      title: Text(
                        '${_moods[record.mood] ?? 'Mood'} · Stress ${record.stress}/10',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (record.note.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(record.note),
                          ],
                          const SizedBox(height: 5),
                          Text(
                            '${date.month}/${date.day}/${date.year}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete check-in',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: _coral,
                        ),
                        onPressed: () => _deleteCheckIn(record),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// WEEKLY REPORT
// ==========================================================

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<_ReportData> _report;
  bool _isMonthly = false;

  @override
  void initState() {
    super.initState();
    _report = _loadReport(_isMonthly);
  }

  Future<_ReportData> _loadReport(bool monthly) async {
    final uid = appState.uid;

    final allTasks = await DbService.instance.tasksOnce(uid);
    final allFocus = await DbService.instance.focusLogsOnce(uid);
    final allCheckIns = await DbService.instance.checkInsOnce(uid);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final start = monthly
        ? DateTime(now.year, now.month, 1)
        : today.subtract(const Duration(days: 6));

    final end = monthly
        ? DateTime(now.year, now.month + 1, 1)
        : today.add(const Duration(days: 1));

    bool isWithinPeriod(DateTime date) {
      return !date.isBefore(start) && date.isBefore(end);
    }

    final periodTasks = allTasks.where((task) {
      final date = DateTime.tryParse(task.dueDate);
      if (date == null) return false;

      final dateOnly = DateTime(date.year, date.month, date.day);
      return isWithinPeriod(dateOnly);
    }).toList();

    final completed = periodTasks.where((task) => task.done).length;
    final pending = periodTasks.length - completed;

    final percentage =
        periodTasks.isEmpty ? 0.0 : completed / periodTasks.length * 100;

    final recentFocus = allFocus.where((focus) {
      final date = DateTime.fromMillisecondsSinceEpoch(focus.createdAt);

      return isWithinPeriod(date) &&
          focus.completed &&
          focus.sessionType == 'focus';
    }).toList();

    final recentCheckIns = allCheckIns.where((checkIn) {
      final date = DateTime.fromMillisecondsSinceEpoch(checkIn.createdAt);
      return isWithinPeriod(date);
    }).toList();

    final totalFocusMinutes = recentFocus.fold<int>(
      0,
      (sum, focus) => sum + focus.minutes,
    );

    final averageStress = recentCheckIns.isEmpty
        ? null
        : recentCheckIns.fold<int>(
              0,
              (sum, checkIn) => sum + checkIn.stress,
            ) /
            recentCheckIns.length;

    final positiveMoods = recentCheckIns.where((checkIn) {
      return checkIn.mood == '😄' || checkIn.mood == '🙂';
    }).length;

    final moodSummary = recentCheckIns.isEmpty
        ? 'No mood records yet'
        : '$positiveMoods / ${recentCheckIns.length} positive check-ins';

    final activityCount = monthly
        ? ((start.weekday - 1 + DateTime(now.year, now.month + 1, 0).day + 6) ~/
            7)
        : 7;

    final dailyActivity = List.generate(activityCount, (index) {
      final dayStart = monthly
          ? start.add(
              Duration(days: index * 7 - (start.weekday - 1)),
            )
          : start.add(Duration(days: index));

      final dayEnd = dayStart.add(const Duration(days: 7));

      final tasksCompleted = periodTasks.where((task) {
        final date = DateTime.tryParse(task.dueDate);
        if (!task.done || date == null) return false;

        final dateOnly = DateTime(date.year, date.month, date.day);

        if (monthly) {
          return !dateOnly.isBefore(dayStart) && dateOnly.isBefore(dayEnd);
        }

        return dateOnly.year == dayStart.year &&
            dateOnly.month == dayStart.month &&
            dateOnly.day == dayStart.day;
      }).length;

      final focusMinutes = recentFocus.where((focus) {
        final date = DateTime.fromMillisecondsSinceEpoch(focus.createdAt);

        if (monthly) {
          return !date.isBefore(dayStart) && date.isBefore(dayEnd);
        }

        return date.year == dayStart.year &&
            date.month == dayStart.month &&
            date.day == dayStart.day;
      }).fold<int>(
        0,
        (sum, focus) => sum + focus.minutes,
      );

      final label = monthly
          ? 'Week ${index + 1}'
          : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][dayStart.weekday - 1];

      return _DailyActivity(
        label: label,
        tasksCompleted: tasksCompleted,
        focusMinutes: focusMinutes,
      );
    });

    final wellnessActivity = List.generate(activityCount, (index) {
      final periodStart = monthly
          ? start.add(
              Duration(days: index * 7 - (start.weekday - 1)),
            )
          : start.add(Duration(days: index));

      final periodEnd = monthly
          ? periodStart.add(const Duration(days: 7))
          : periodStart.add(const Duration(days: 1));

      final periodCheckIns = recentCheckIns.where((checkIn) {
        final date = DateTime.fromMillisecondsSinceEpoch(
          checkIn.createdAt,
        );
        return !date.isBefore(periodStart) && date.isBefore(periodEnd);
      }).toList();

      final average = periodCheckIns.isEmpty
          ? null
          : periodCheckIns.fold<int>(
                0,
                (sum, checkIn) => sum + checkIn.stress,
              ) /
              periodCheckIns.length;

      return _StressActivity(
        label: monthly
            ? 'W${index + 1}'
            : const [
                'M',
                'T',
                'W',
                'T',
                'F',
                'S',
                'S'
              ][periodStart.weekday - 1],
        averageStress: average,
        checkInCount: periodCheckIns.length,
      );
    });

    return _ReportData(
      totalTasks: periodTasks.length,
      completedTasks: completed,
      pendingTasks: pending,
      percentage: percentage,
      totalFocusMinutes: totalFocusMinutes,
      averageStress: averageStress,
      moodSummary: moodSummary,
      checkInCount: recentCheckIns.length,
      dailyActivity: dailyActivity,
      wellnessActivity: wellnessActivity,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _report = _loadReport(_isMonthly);
    });

    try {
      await _report;
    } catch (_) {
      // The FutureBuilder displays the error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(_isMonthly ? 'Monthly Report' : 'Weekly Report'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh report',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_ReportData>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 12),
                    const Text('Unable to load your report.'),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!;
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Weekly'),
                    icon: Icon(Icons.calendar_view_week),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Monthly'),
                    icon: Icon(Icons.calendar_month),
                  ),
                ],
                selected: <bool>{_isMonthly},
                onSelectionChanged: (selection) {
                  final monthly = selection.first;
                  if (monthly == _isMonthly) return;

                  setState(() {
                    _isMonthly = monthly;
                    _report = _loadReport(_isMonthly);
                  });
                },
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: context.syncCard,
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.insights_rounded,
                      color: isDark ? _mint : _mintDark,
                      size: 28,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isMonthly
                          ? 'Your monthly progress'
                          : 'Your weekly progress',
                      style: TextStyle(
                        color: context.syncInk,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _isMonthly
                          ? 'A look at your tasks, focus sessions, and well-being this month.'
                          : 'A look at your tasks, focus sessions, and well-being over the last 7 days.',
                      style: TextStyle(
                        color: context.syncSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // SUMMARY STATISTICS
              const SizedBox(height: 14),

              // ACTIVITY CHART
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isMonthly
                            ? 'Your Weekly Activity'
                            : 'Your Daily Activity',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isMonthly
                            ? 'Completed tasks and focused minutes by week'
                            : 'Completed tasks and focused minutes by day',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),
                      _ActivityChart(activity: data.dailyActivity),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // WELLNESS OVERVIEW
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.favorite_outline_rounded,
                            color: context.syncAccent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Wellness Overview',
                            style: TextStyle(
                              color: context.syncInk,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _WellnessMetric(
                              label: 'Check-ins',
                              value: '${data.checkInCount}',
                              icon: Icons.edit_calendar_outlined,
                              color: const Color(0xFF79A9D1),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _WellnessMetric(
                              label: 'Average stress',
                              value: data.averageStress == null
                                  ? 'No data'
                                  : '${data.averageStress!.toStringAsFixed(1)} / 10',
                              icon: Icons.spa_outlined,
                              color: const Color(0xFF5DBB96),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Mood summary',
                        style: TextStyle(
                          color: context.syncInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data.moodSummary,
                        style: TextStyle(
                          color: context.syncSubtle,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _isMonthly ? 'Stress by week' : 'Stress by day',
                        style: TextStyle(
                          color: context.syncInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Average recorded stress level',
                        style: TextStyle(
                          color: context.syncSubtle,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _StressTrendChart(
                        activity: data.wellnessActivity,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildTip(data, _isMonthly),
              const SizedBox(height: 16),
              Text(
                'Small steps count. Remember to balance productivity with rest.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTip(_ReportData data, bool monthly) {
    String title;
    String message;
    IconData icon;

    if (data.totalTasks == 0) {
      title = 'Start with a plan';
      message = monthly
          ? 'No tasks were recorded this month. Try listing your upcoming work and setting realistic deadlines.'
          : 'No tasks were recorded this week. Try listing your upcoming work and setting realistic deadlines.';
      icon = Icons.event_note_outlined;
    } else if (data.averageStress != null && data.averageStress! >= 7) {
      title = 'Make time to recharge';
      message =
          'Your recorded stress level is high. Consider taking short breaks, getting enough sleep, and asking for support when needed.';
      icon = Icons.spa_outlined;
    } else if (data.percentage < 50) {
      title = 'Take it one step at a time';
      message =
          'Try dividing larger assignments into smaller tasks. Focus on one manageable step at a time.';
      icon = Icons.lightbulb_outline;
    } else if (data.totalFocusMinutes == 0) {
      title = 'Build a focus routine';
      message =
          'Try using the Focus Timer for a short study session, followed by a relaxing break.';
      icon = Icons.timer_outlined;
    } else {
      title = 'Keep up the balance!';
      message =
          'You are making progress. Continue maintaining a healthy balance between studying and resting.';
      icon = Icons.celebration_outlined;
    }

    return Container(
      decoration: BoxDecoration(
        color: context.syncCard2,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _coral, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.syncInk,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: TextStyle(
                    color: context.syncSubtle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// REPORT DATA
// ==========================================================

class _ReportData {
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final double percentage;
  final int totalFocusMinutes;
  final double? averageStress;
  final String moodSummary;
  final int checkInCount;
  final List<_DailyActivity> dailyActivity;
  final List<_StressActivity> wellnessActivity;

  const _ReportData({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.percentage,
    required this.totalFocusMinutes,
    required this.averageStress,
    required this.moodSummary,
    required this.checkInCount,
    required this.dailyActivity,
    required this.wellnessActivity,
  });
}

class _DailyActivity {
  final String label;
  final int tasksCompleted;
  final int focusMinutes;

  const _DailyActivity({
    required this.label,
    required this.tasksCompleted,
    required this.focusMinutes,
  });
}

class _StressActivity {
  final String label;
  final double? averageStress;
  final int checkInCount;

  const _StressActivity({
    required this.label,
    required this.averageStress,
    required this.checkInCount,
  });
}

// ==========================================================
// DAILY ACTIVITY CHART
// ==========================================================

class _WellnessMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _WellnessMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.syncCard2,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.syncInk,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.syncSubtle,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _StressTrendChart extends StatelessWidget {
  final List<_StressActivity> activity;

  const _StressTrendChart({
    required this.activity,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = activity.any(
      (period) => period.averageStress != null,
    );

    if (!hasData) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
        decoration: BoxDecoration(
          color: context.syncCard2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'No wellness check-ins recorded during this period.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.syncSubtle,
            fontSize: 12,
          ),
        ),
      );
    }

    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: activity.map((period) {
          final stress = period.averageStress;
          final barHeight = stress == null ? 3.0 : 76.0 * stress / 10;
          final color = stress == null
              ? context.syncCard2
              : stress >= 7
                  ? const Color(0xFFE58B79)
                  : stress >= 4
                      ? const Color(0xFFE5B36B)
                      : const Color(0xFF5DBB96);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 18,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        stress == null ? '—' : stress.toStringAsFixed(1),
                        style: TextStyle(
                          color: context.syncInk,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: double.infinity,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  SizedBox(
                    height: 16,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        period.label,
                        style: TextStyle(
                          color: context.syncSubtle,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActivityChart extends StatefulWidget {
  final List<_DailyActivity> activity;

  const _ActivityChart({
    required this.activity,
  });

  @override
  State<_ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<_ActivityChart> {
  bool _showFocus = false;

  @override
  Widget build(BuildContext context) {
    final accent =
        _showFocus ? const Color(0xFF9A91D0) : const Color(0xFF5DBB96);

    final values = widget.activity.map((day) {
      return _showFocus ? day.focusMinutes : day.tasksCompleted;
    }).toList();

    final maxValue = values.fold<int>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );

    final scale = maxValue == 0 ? 1 : maxValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.syncCard2,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Expanded(
                child: _chartModeButton(
                  label: 'Tasks',
                  icon: Icons.check_circle_outline_rounded,
                  selected: !_showFocus,
                  onTap: () => setState(() => _showFocus = false),
                ),
              ),
              Expanded(
                child: _chartModeButton(
                  label: 'Focus time',
                  icon: Icons.timer_outlined,
                  selected: _showFocus,
                  onTap: () => setState(() => _showFocus = true),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              _showFocus ? 'Focused minutes' : 'Completed tasks',
              style: TextStyle(
                color: context.syncInk,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              _showFocus ? 'Minutes' : 'Tasks',
              style: TextStyle(
                color: context.syncSubtle,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.activity.isEmpty)
          Container(
            height: 150,
            alignment: Alignment.center,
            child: Text(
              'No activity recorded for this period yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.syncSubtle,
                fontSize: 12,
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(widget.activity.length, (index) {
                final day = widget.activity[index];
                final value = values[index];
                final barHeight = value == 0 ? 3.0 : 88.0 * value / scale;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 18,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$value',
                              style: TextStyle(
                                color: context.syncInk,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: barHeight,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: value == 0 ? context.syncCard2 : accent,
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 17,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              day.label,
                              style: TextStyle(
                                color: context.syncSubtle,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                _showFocus
                    ? 'Minutes focused in each period'
                    : 'Tasks completed in each period',
                style: TextStyle(
                  color: context.syncSubtle,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _chartModeButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? context.syncCard : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? context.syncAccent : context.syncSubtle,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? context.syncInk : context.syncSubtle,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// REPORT STAT CARD
// ==========================================================

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.syncCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.22),
        ),
      ),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.syncInk,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.syncSubtle,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
// REPORT ROW
// ==========================================================

class _ReportRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReportRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
