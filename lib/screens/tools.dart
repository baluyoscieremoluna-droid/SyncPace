import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../db/db_service.dart';
import '../models.dart';

// ==========================================================
// SYNCPACE COLORS
// ==========================================================

const Color _mint = Color(0xFFA8DCC5);
const Color _mintDark = Color(0xFF65B99A);
const Color _cream = Color(0xFFFFF9F0);
const Color _coral = Color(0xFFED806B);
const Color _softPink = Color(0xFFFFE3DC);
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

class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  Timer? _timer;
  DateTime? _endTime;

  String _mode = 'Focus';
  int _selectedMinutes = 25;
  int _remainingSeconds = 25 * 60;

  bool _running = false;
  bool _saving = false;

  final Map<String, int> _durations = {
    'Focus': 25,
    'Short Break': 5,
    'Long Break': 15,
  };

  Color get _modeColor {
    switch (_mode) {
      case 'Short Break':
        return _mintDark;
      case 'Long Break':
        return _lavender;
      default:
        return _coral;
    }
  }

  String get _timeText {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _selectMode(String mode) {
    if (_saving) return;

    _timer?.cancel();
    _endTime = null;

    final minutes = _durations[mode] ?? 25;

    setState(() {
      _mode = mode;
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _running = false;
    });
  }

  void _selectMinutes(int minutes) {
    if (_saving) return;

    _timer?.cancel();
    _endTime = null;

    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _running = false;
    });
  }

  Future<void> _setCustomDuration() async {
    if (_running || _saving) return;

    final controller = TextEditingController(
      text: _selectedMinutes.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Custom duration'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Minutes',
              hintText: 'Enter 1 to 180 minutes',
              suffixText: 'min',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final minutes = int.tryParse(controller.text.trim());

                if (minutes == null || minutes < 1 || minutes > 180) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a duration from 1 to 180 minutes.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, minutes);
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null && mounted) {
      _selectMinutes(result);
    }
  }

  void _start() {
    if (_running || _remainingSeconds <= 0 || _saving) return;

    _endTime = DateTime.now().add(
      Duration(seconds: _remainingSeconds),
    );

    setState(() => _running = true);

    _timer?.cancel();

    // Recalculate from the target time instead of subtracting one
    // second per tick. This helps reduce countdown drift.
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        final endTime = _endTime;
        if (endTime == null) return;

        final secondsLeft = endTime.difference(DateTime.now()).inSeconds;

        if (secondsLeft <= 0) {
          timer.cancel();
          _endTime = null;

          setState(() {
            _remainingSeconds = 0;
            _running = false;
          });

          _completeSession();
          return;
        }

        if (_remainingSeconds != secondsLeft) {
          setState(() {
            _remainingSeconds = secondsLeft;
          });
        }
      },
    );
  }

  void _pause() {
    if (!_running) return;

    final endTime = _endTime;

    _timer?.cancel();
    _endTime = null;

    final secondsLeft = endTime == null
        ? _remainingSeconds
        : endTime.difference(DateTime.now()).inSeconds;

    setState(() {
      _remainingSeconds = secondsLeft.clamp(0, _selectedMinutes * 60);
      _running = false;
    });

    if (_remainingSeconds == 0) {
      _completeSession();
    }
  }

  void _reset() {
    _timer?.cancel();
    _endTime = null;

    setState(() {
      _remainingSeconds = _selectedMinutes * 60;
      _running = false;
    });
  }

  Future<void> _completeSession() async {
    if (_mode != 'Focus' || _saving) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$_mode completed. Great job!'),
          ),
        );
      }
      return;
    }

    setState(() => _saving = true);

    try {
      await DbService.instance.saveFocusLog(
        uid: appState.uid,
        minutes: _selectedMinutes,
        sessionType: 'focus',
        completed: true,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Focus session completed and saved!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save focus session: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _endTime = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = _selectedMinutes * 60;
    final progress = totalSeconds == 0
        ? 0.0
        : (1 - _remainingSeconds / totalSeconds).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Timer'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 8),
          const Icon(
            Icons.spa_rounded,
            size: 48,
            color: _mintDark,
          ),
          const SizedBox(height: 12),
          const Text(
            'Make time for what matters.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Work at your own pace and remember to rest.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 26),

          // TIMER MODES
          Container(
            decoration: _softDecoration(),
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: _durations.keys.map((mode) {
                return ChoiceChip(
                  label: Text(mode),
                  selected: _mode == mode,
                  selectedColor: _mint,
                  onSelected: _saving ? null : (_) => _selectMode(mode),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),

          // COUNTDOWN
          Center(
            child: SizedBox(
              width: 255,
              height: 255,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 13,
                      backgroundColor: _mint.withValues(alpha: 0.35),
                      valueColor: AlwaysStoppedAnimation<Color>(_modeColor),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _mode.toUpperCase(),
                        style: TextStyle(
                          color: _modeColor,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _timeText,
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _saving
                            ? 'Saving session...'
                            : _running
                                ? 'Stay focused'
                                : _remainingSeconds == 0
                                    ? 'Session complete'
                                    : 'Ready when you are',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // DURATION PRESETS
          const Text(
            'Choose duration',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [15, 25, 45, 60].map((minutes) {
              return ChoiceChip(
                label: Text('$minutes min'),
                selected: _selectedMinutes == minutes,
                onSelected: _saving ? null : (_) => _selectMinutes(minutes),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: _running || _saving ? null : _setCustomDuration,
              icon: const Icon(Icons.tune),
              label: const Text('Custom duration'),
            ),
          ),
          const SizedBox(height: 18),

          // TIMER CONTROLS
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _coral,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _saving ? null : (_running ? _pause : _start),
                  icon: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(_running ? 'Pause' : 'Start'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _reset,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // REST REMINDER
          Container(
            decoration: _softDecoration(color: _softPink),
            padding: const EdgeInsets.all(16),
            child: const Row(
              children: [
                Icon(Icons.favorite_outline, color: _coral, size: 25),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Rest is productive too. Take breaks whenever you need them.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'A little progress each day adds up.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// WELLNESS CHECK-IN
// ==========================================================

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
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
      await DbService.instance.deleteCheckIn(record.id);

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
            stream: DbService.instance.watchCheckIns(appState.uid),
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

  @override
  void initState() {
    super.initState();
    _report = _loadReport();
  }

  Future<_ReportData> _loadReport() async {
    final uid = appState.uid;

    final allTasks = await DbService.instance.tasksOnce(uid);
    final allFocus = await DbService.instance.focusLogsOnce(uid);
    final allCheckIns = await DbService.instance.checkInsOnce(uid);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    final end = today.add(const Duration(days: 1));

    bool isWithinWeek(DateTime date) {
      return !date.isBefore(start) && date.isBefore(end);
    }

    final weekTasks = allTasks.where((task) {
      final date = DateTime.tryParse(task.dueDate);
      if (date == null) return false;

      return isWithinWeek(DateTime(date.year, date.month, date.day));
    }).toList();

    final completed = weekTasks.where((task) => task.done).length;
    final pending = weekTasks.length - completed;

    final percentage =
        weekTasks.isEmpty ? 0.0 : completed / weekTasks.length * 100;

    final recentFocus = allFocus.where((focus) {
      final date = DateTime.fromMillisecondsSinceEpoch(focus.createdAt);

      return isWithinWeek(date) &&
          focus.completed &&
          focus.sessionType == 'focus';
    }).toList();

    final recentCheckIns = allCheckIns.where((checkIn) {
      final date = DateTime.fromMillisecondsSinceEpoch(checkIn.createdAt);
      return isWithinWeek(date);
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

    final dailyActivity = List.generate(7, (index) {
      final day = start.add(Duration(days: index));

      final tasksCompleted = weekTasks.where((task) {
        final date = DateTime.tryParse(task.dueDate);

        return task.done &&
            date != null &&
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).length;

      final focusMinutes = recentFocus.where((focus) {
        final date = DateTime.fromMillisecondsSinceEpoch(focus.createdAt);

        return date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).fold<int>(
        0,
        (sum, focus) => sum + focus.minutes,
      );

      return _DailyActivity(
        label: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
        tasksCompleted: tasksCompleted,
        focusMinutes: focusMinutes,
      );
    });

    return _ReportData(
      totalTasks: weekTasks.length,
      completedTasks: completed,
      pendingTasks: pending,
      percentage: percentage,
      totalFocusMinutes: totalFocusMinutes,
      averageStress: averageStress,
      moodSummary: moodSummary,
      checkInCount: recentCheckIns.length,
      dailyActivity: dailyActivity,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _report = _loadReport();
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
      appBar: AppBar(
        title: const Text('Weekly Report'),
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

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                decoration: _softDecoration(),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      color: _mintDark,
                      size: 28,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your weekly progress',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'A look at your tasks, focus sessions, and well-being over the last 7 days.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // SUMMARY STATISTICS
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Completed Tasks',
                      value: '${data.completedTasks}',
                      icon: Icons.check_circle_outline,
                      color: _mintDark,
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      label: 'Pending Tasks',
                      value: '${data.pendingTasks}',
                      icon: Icons.pending_actions,
                      color: _coral,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Total Tasks',
                      value: '${data.totalTasks}',
                      icon: Icons.task_alt,
                      color: _mintDark,
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      label: 'Focus Minutes',
                      value: '${data.totalFocusMinutes}',
                      icon: Icons.timer_outlined,
                      color: _lavender,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Wellness Check-ins',
                      value: '${data.checkInCount}',
                      icon: Icons.favorite_outline,
                      color: _coral,
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      label: 'Average Stress',
                      value: data.averageStress == null
                          ? '-'
                          : '${data.averageStress!.toStringAsFixed(1)}/10',
                      icon: Icons.spa_outlined,
                      color: _mintDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // TASK COMPLETION
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.flag_outlined, color: _mintDark),
                          SizedBox(width: 8),
                          Text(
                            'Weekly Task Completion',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      LinearProgressIndicator(
                        value: data.percentage / 100,
                        minHeight: 13,
                        borderRadius: BorderRadius.circular(10),
                        backgroundColor: _mint.withValues(alpha: 0.4),
                        color: _mintDark,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${data.percentage.toStringAsFixed(0)}% completed',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${data.completedTasks} completed out of ${data.totalTasks} tasks',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ACTIVITY CHART
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Daily Activity',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Completed tasks and focused minutes',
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
                      const Row(
                        children: [
                          Icon(Icons.favorite_outline, color: _coral),
                          SizedBox(width: 8),
                          Text(
                            'Wellness Overview',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _ReportRow(
                        label: 'Check-ins recorded',
                        value: '${data.checkInCount}',
                      ),
                      _ReportRow(
                        label: 'Positive moods',
                        value: data.moodSummary,
                      ),
                      _ReportRow(
                        label: 'Average stress',
                        value: data.averageStress == null
                            ? '-'
                            : '${data.averageStress!.toStringAsFixed(1)} / 10',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildTip(data),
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

  Widget _buildTip(_ReportData data) {
    String title;
    String message;
    IconData icon;

    if (data.totalTasks == 0) {
      title = 'Start with a plan';
      message =
          'No tasks were recorded this week. Try listing your upcoming work and setting realistic deadlines.';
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
      decoration: _softDecoration(color: _softPink),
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
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(message),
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

// ==========================================================
// DAILY ACTIVITY CHART
// ==========================================================

class _ActivityChart extends StatelessWidget {
  final List<_DailyActivity> activity;

  const _ActivityChart({
    required this.activity,
  });

  @override
  Widget build(BuildContext context) {
    final maxTasks = activity.fold<int>(
      0,
      (max, day) => day.tasksCompleted > max ? day.tasksCompleted : max,
    );

    final maxFocus = activity.fold<int>(
      0,
      (max, day) => day.focusMinutes > max ? day.focusMinutes : max,
    );

    final taskScale = maxTasks == 0 ? 1 : maxTasks;
    final focusScale = maxFocus == 0 ? 1 : maxFocus;

    return Column(
      children: [
        SizedBox(
          height: 155,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: activity.map((day) {
              final taskHeight =
                  maxTasks == 0 ? 0.0 : 100 * day.tasksCompleted / taskScale;

              final focusHeight =
                  maxFocus == 0 ? 0.0 : 100 * day.focusMinutes / focusScale;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${day.tasksCompleted}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: taskHeight == 0 ? 3 : taskHeight,
                        decoration: BoxDecoration(
                          color: _mintDark,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: focusHeight == 0 ? 3 : focusHeight,
                        decoration: BoxDecoration(
                          color: _coral,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        day.label,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 8,
          children: [
            _LegendItem(color: _mintDark, label: 'Tasks completed'),
            _LegendItem(color: _coral, label: 'Focus minutes'),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

// ==========================================================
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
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
