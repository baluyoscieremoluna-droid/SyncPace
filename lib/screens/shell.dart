import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../db/db_service.dart';
import '../models.dart';
import 'notes_profile.dart';
import 'tools.dart';

// ==========================================================
// SYNCPACE COLORS
// ==========================================================

const Color syncMint = Color(0xFFA8DCC5);
const Color syncMintDark = Color(0xFF65B99A);
const Color syncCream = Color(0xFFFFF9F0);
const Color syncCoral = Color(0xFFED806B);
const Color syncText = Color(0xFF373936);
const Color syncMuted = Color(0xFF898B85);

const Color syncDarkBackground = Color(0xFF202B27);
const Color syncDarkCard = Color(0xFF2D3934);

const List<Color> taskColors = [
  Color(0xFFA8DCC5),
  Color(0xFFFFD8C9),
  Color(0xFFFFE9A8),
  Color(0xFFDCD6FA),
  Color(0xFFBFDDF5),
  Color(0xFFF4C8D9),
];

const List<int> reminderOptions = [0, 5, 10, 15, 30, 60, 120, 1440];

const List<String> _calendarMonths = [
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

// ==========================================================
// HELPERS
// ==========================================================

Color _cardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? syncDarkCard : syncCream;

Color _textColor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Color _mutedColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? Colors.white70
        : syncMuted;

Color _taskColor(String value) {
  try {
    final cleaned = value.replaceAll('#', '');
    final hex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    return Color(int.parse(hex, radix: 16));
  } catch (_) {
    return syncMint;
  }
}

String _colorToHex(Color color) =>
    color.toARGB32().toRadixString(16).substring(2).toUpperCase();

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _timeLabel(String value) {
  if (value.isEmpty) return '';

  final parts = value.split(':');
  if (parts.length != 2) return value;

  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);

  if (hour == null || minute == null) return value;

  final time = TimeOfDay(hour: hour, minute: minute);
  final hourText = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

  return '$hourText:${two(time.minute)} '
      '${time.period == DayPeriod.am ? 'AM' : 'PM'}';
}

String _greeting() {
  final hour = DateTime.now().hour;

  if (hour < 12) return 'Good morning';
  if (hour < 18) return 'Good afternoon';
  return 'Good evening';
}

String _reminderLabel(int minutes) {
  if (minutes == 0) return 'At task time';
  if (minutes == 1440) return '1 day before';
  if (minutes == 60) return '1 hour before';
  if (minutes == 120) return '2 hours before';
  return '$minutes minutes before';
}

List<int> _cleanReminderIntervals(List<int> values) {
  return values.where((value) => value >= 0).toSet().toList()..sort();
}

int _completedSubtasks(List<String> subtasks) {
  return subtasks.where((item) => item.startsWith('[x] ')).length;
}

int _taskDurationMinutes(Task task) {
  if (task.isAllDay) return 0;

  final start = task.startTime.isNotEmpty ? task.startTime : task.dueTime;

  if (start.isEmpty || task.endTime.isEmpty) return 0;

  final startParts = start.split(':');
  final endParts = task.endTime.split(':');

  if (startParts.length != 2 || endParts.length != 2) return 0;

  final startHour = int.tryParse(startParts[0]);
  final startMinute = int.tryParse(startParts[1]);
  final endHour = int.tryParse(endParts[0]);
  final endMinute = int.tryParse(endParts[1]);

  if (startHour == null ||
      startMinute == null ||
      endHour == null ||
      endMinute == null) {
    return 0;
  }

  final startTotal = startHour * 60 + startMinute;
  final endTotal = endHour * 60 + endMinute;

  return endTotal > startTotal ? endTotal - startTotal : 0;
}

String _durationLabel(int minutes) {
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;

  if (hours == 0) return '${remainingMinutes}m';
  if (remainingMinutes == 0) return '${hours}h';

  return '${hours}h ${remainingMinutes}m';
}

// ==========================================================
// MAIN NAVIGATION
// ==========================================================

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _goToTab(int index) {
    if (index < 0 || index > 5) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final syncTheme = Theme.of(context).copyWith(
      scaffoldBackgroundColor: isDark ? syncDarkBackground : syncMint,
      cardColor: isDark ? syncDarkCard : syncCream,
      colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: syncCoral,
            secondary: syncMintDark,
            surface: isDark ? syncDarkCard : syncCream,
            onSurface: isDark ? Colors.white : syncText,
          ),
    );

    final tabs = [
      HomeTab(
        onOpenPlanner: () => _goToTab(1),
        onOpenFocus: () => _goToTab(2),
        onOpenProgress: () => _goToTab(3),
        onOpenNotes: () => _goToTab(4),
      ),
      const TasksTab(),
      const FocusTimerScreen(),
      const ReportScreen(),
      const NotesTab(),
      const ProfileTab(),
    ];

    return Theme(
      data: syncTheme,
      child: Scaffold(
        backgroundColor: isDark ? syncDarkBackground : syncMint,
        body: SafeArea(
          child: IndexedStack(
            index: _index,
            children: tabs,
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: 70,
          backgroundColor: isDark ? syncDarkCard : syncCream,
          indicatorColor: syncCoral.withValues(alpha: 0.18),
          selectedIndex: _index,
          onDestinationSelected: _goToTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Planner',
            ),
            NavigationDestination(
              icon: Icon(Icons.timer_outlined),
              selectedIcon: Icon(Icons.timer_rounded),
              label: 'Focus',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Progress',
            ),
            NavigationDestination(
              icon: Icon(Icons.sticky_note_2_outlined),
              selectedIcon: Icon(Icons.sticky_note_2_rounded),
              label: 'Notes',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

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

  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final textColor = _textColor(context);
    final mutedColor = _mutedColor(context);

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

        final dailyTasks = allTasks
            .where((task) => task.dueDate == fmtDate(_selectedDate))
            .toList()
          ..sort(_sortTasks);

        final completed = dailyTasks.where((task) => task.done).length;
        final remaining = dailyTasks.length - completed;

        final progress =
            dailyTasks.isEmpty ? 0.0 : completed / dailyTasks.length;

        final today = _sameDay(_selectedDate, DateTime.now());

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            // Greeting and add task button.
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()}, ${appState.displayName}!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Make today count, one task at a time.',
                        style: TextStyle(color: mutedColor),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 23,
                  backgroundColor: syncCoral.withValues(alpha: 0.18),
                  child: IconButton(
                    tooltip: 'Add task',
                    onPressed: () => showTaskSheet(context),
                    icon: const Icon(
                      Icons.add_rounded,
                      color: syncCoral,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Selected date.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      today ? 'TODAY' : 'SELECTED DAY',
                      style: TextStyle(
                        color: mutedColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      prettyDate(fmtDate(_selectedDate)),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Return to today',
                  onPressed: () {
                    setState(() => _selectedDate = DateTime.now());
                  },
                  icon: const Icon(
                    Icons.today_outlined,
                    color: syncCoral,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Calendar with task indicators.
            _TaskCalendar(
              selectedDate: _selectedDate,
              tasks: allTasks,
              onDateSelected: (date) {
                setState(() => _selectedDate = date);
              },
            ),

            const SizedBox(height: 20),

            // Daily schedule heading.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  today ? "TODAY'S SCHEDULE" : 'DAILY SCHEDULE',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.5,
                    color: textColor,
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenPlanner,
                  child: const Text(
                    'VIEW PLANNER',
                    style: TextStyle(
                      color: syncCoral,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData)
              const Padding(
                padding: EdgeInsets.all(25),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (dailyTasks.isEmpty)
              _emptySchedule(context)
            else ...[
              // Daily completion progress.
              Card(
                color: _cardColor(context),
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$completed of ${dailyTasks.length} tasks completed',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                          Text(
                            '${(progress * 100).round()}%',
                            style: const TextStyle(
                              color: syncCoral,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: syncMintDark.withValues(alpha: 0.2),
                          color: syncCoral,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        remaining == 0
                            ? 'Great job! You finished your schedule.'
                            : '$remaining tasks left. Keep going!',
                        style: TextStyle(
                          fontSize: 12,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ...dailyTasks.take(5).map(
                    (task) => TaskTile(task: task),
                  ),
              if (dailyTasks.length > 5)
                TextButton(
                  onPressed: widget.onOpenPlanner,
                  child: Text(
                    'See all ${dailyTasks.length} tasks',
                    style: const TextStyle(color: syncCoral),
                  ),
                ),
            ],

            // Study-life balance summary.
            const SizedBox(height: 20),
            _StudyBalanceCard(tasks: dailyTasks),

            const SizedBox(height: 20),

            // Quick actions.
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
                  color: const Color(0xFFD9F0E4),
                  onTap: widget.onOpenFocus,
                ),
                const SizedBox(width: 8),
                _QuickAction(
                  icon: Icons.favorite_outline,
                  label: 'Wellness',
                  color: const Color(0xFFFFE3DC),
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
                  color: const Color(0xFFE7E5FA),
                  onTap: widget.onOpenProgress,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Notes shortcut.
            Card(
              color: _cardColor(context),
              elevation: 1,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFE3DC),
                  child: Icon(
                    Icons.sticky_note_2_outlined,
                    color: syncCoral,
                  ),
                ),
                title: Text(
                  'My Notes',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                subtitle: Text(
                  'Save ideas, thoughts, and important reminders.',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onOpenNotes,
              ),
            ),

            const SizedBox(height: 12),

            // Wellness reminder.
            const Card(
              color: Color(0xFFFFE3DC),
              elevation: 0,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 30,
                      color: syncCoral,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Remember to take a break!',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: syncText,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Your well-being matters just as much as your productivity.',
                            style: TextStyle(
                              fontSize: 12,
                              color: syncText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptySchedule(BuildContext context) {
    return Card(
      color: _cardColor(context),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(
              Icons.event_available_outlined,
              color: syncMintDark,
              size: 42,
            ),
            const SizedBox(height: 10),
            Text(
              'Nothing scheduled for this day.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _textColor(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Enjoy some free time or add a task to your planner.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _mutedColor(context),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => showTaskSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Add a task'),
              style: FilledButton.styleFrom(
                backgroundColor: syncCoral,
                foregroundColor: Colors.white,
              ),
            ),
          ],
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
    required this.onDateSelected,
  });

  final DateTime selectedDate;
  final List<Task> tasks;
  final ValueChanged<DateTime> onDateSelected;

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

    final taskDates = tasks.map((task) => task.dueDate).toSet();

    return Card(
      color: _cardColor(context),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                    color: _textColor(context),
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
                for (final day in [
                  'S',
                  'M',
                  'T',
                  'W',
                  'T',
                  'F',
                  'S',
                ])
                  Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: syncMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 5,
                crossAxisSpacing: 5,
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
                final hasTasks = taskDates.contains(fmtDate(date));

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onDateSelected(date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? syncCoral
                          : isToday
                              ? syncMint.withValues(alpha: 0.5)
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
                            color:
                                isSelected ? Colors.white : _textColor(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasTasks
                                ? isSelected
                                    ? Colors.white
                                    : syncCoral
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: syncCoral,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Scheduled tasks',
                  style: TextStyle(
                    fontSize: 11,
                    color: _mutedColor(context),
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
        elevation: 1,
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
                Icon(icon, size: 25, color: syncText),
                const SizedBox(height: 7),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: syncText,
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
// PLANNER TAB
// ==========================================================

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  late final Stream<List<Task>> _tasks =
      DbService.instance.watchTasks(appState.uid);

  String _filter = 'All';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Task>>(
      stream: _tasks,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState(
            context,
            'Unable to load planner tasks.',
            snapshot.error.toString(),
          );
        }

        final allTasks = snapshot.data ?? [];
        final completed = allTasks.where((task) => task.done).length;
        final pending = allTasks.length - completed;

        final filtered = allTasks.where((task) {
          if (_filter == 'Pending' && task.done) return false;
          if (_filter == 'Done' && !task.done) return false;

          final query = _search.trim().toLowerCase();
          if (query.isEmpty) return true;

          return task.title.toLowerCase().contains(query) ||
              task.subject.toLowerCase().contains(query) ||
              task.description.toLowerCase().contains(query);
        }).toList()
          ..sort((a, b) {
            if (a.pinned != b.pinned) {
              return a.pinned ? -1 : 1;
            }

            final dateCompare = a.dueDate.compareTo(b.dueDate);
            if (dateCompare != 0) return dateCompare;

            return _sortTasks(a, b);
          });

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            Text(
              'My Planner',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _textColor(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Organize your responsibilities and manage your time.',
              style: TextStyle(color: _mutedColor(context)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _SummaryBox(
                    label: 'Total',
                    value: '${allTasks.length}',
                    icon: Icons.assignment_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryBox(
                    label: 'Completed',
                    value: '$completed',
                    icon: Icons.check_circle_outline,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryBox(
                    label: 'Remaining',
                    value: '$pending',
                    icon: Icons.pending_actions_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (value) {
                setState(() => _search = value);
              },
              decoration: InputDecoration(
                hintText: 'Search tasks, subjects...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: _cardColor(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: ['All', 'Pending', 'Done'].map((filter) {
                return ChoiceChip(
                  label: Text(filter),
                  selected: _filter == filter,
                  selectedColor: syncCoral.withValues(alpha: 0.2),
                  onSelected: (_) {
                    setState(() => _filter = filter);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (filtered.isEmpty)
              _emptyPlanner(context)
            else ...[
              Text(
                '${filtered.length} ${filtered.length == 1 ? 'task' : 'tasks'}',
                style: TextStyle(
                  color: _mutedColor(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...filtered.map(
                (task) => TaskTile(
                  task: task,
                  showDate: true,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => showTaskSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('Add a new task'),
                style: FilledButton.styleFrom(
                  backgroundColor: syncCoral,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptyPlanner(BuildContext context) {
    return Card(
      color: _cardColor(context),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 40,
              color: syncMintDark,
            ),
            const SizedBox(height: 10),
            Text(
              'No tasks found.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _textColor(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _search.isNotEmpty
                  ? 'Try another search term.'
                  : 'Add a task to start organizing your schedule.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedColor(context)),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// ERROR STATE
// ==========================================================

Widget _errorState(
  BuildContext context,
  String message,
  String details,
) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: syncCoral,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: _textColor(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            details,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _mutedColor(context),
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

// ==========================================================
// TASK SUMMARY BOX
// ==========================================================

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _cardColor(context),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 5,
          vertical: 13,
        ),
        child: Column(
          children: [
            Icon(icon, color: syncMintDark, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _textColor(context),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: _mutedColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// STUDY-LIFE BALANCE CARD
// ==========================================================

class _StudyBalanceCard extends StatelessWidget {
  const _StudyBalanceCard({
    required this.tasks,
  });

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final scheduledMinutes = tasks.where((task) => !task.done).fold<int>(
          0,
          (total, task) => total + _taskDurationMinutes(task),
        );

    final studyGoal = appState.studyGoalMinutes;
    final dailyLimit = appState.dailyStudyLimitMinutes;
    final restGoal = appState.restGoalMinutes;

    final progress =
        studyGoal <= 0 ? 0.0 : (scheduledMinutes / studyGoal).clamp(0.0, 1.0);

    return Card(
      color: _cardColor(context),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFD9F0E4),
                  child: Icon(
                    Icons.balance_rounded,
                    color: syncMintDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Study-Life Balance',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _textColor(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Scheduled study time',
              style: TextStyle(
                color: _mutedColor(context),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _durationLabel(scheduledMinutes),
              style: TextStyle(
                color: _textColor(context),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: syncMintDark.withValues(alpha: 0.2),
                color: syncMintDark,
              ),
            ),
            const SizedBox(height: 14),
            _balanceRow(
              context,
              'Daily study goal',
              _durationLabel(studyGoal),
              Icons.flag_outlined,
            ),
            _balanceRow(
              context,
              'Daily study limit',
              _durationLabel(dailyLimit),
              Icons.timer_outlined,
            ),
            _balanceRow(
              context,
              'Daily rest goal',
              _durationLabel(restGoal),
              Icons.spa_outlined,
            ),
            const SizedBox(height: 8),
            Text(
              scheduledMinutes > dailyLimit
                  ? 'Your scheduled tasks exceed your daily study limit. Consider moving some tasks.'
                  : 'Remember to leave enough time for rest and personal activities.',
              style: TextStyle(
                fontSize: 11,
                color: _mutedColor(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Based on pending tasks with scheduled start and end times.',
              style: TextStyle(
                fontSize: 10,
                color: _mutedColor(context),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _balanceRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: syncMintDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: _mutedColor(context),
                fontSize: 12,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: _textColor(context),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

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

  Color _priorityColor() {
    switch (task.priority) {
      case 'High':
        return Colors.red;
      case 'Low':
        return Colors.green;
      default:
        return Colors.orange;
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
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _changeDone(
    BuildContext context,
    bool done,
  ) async {
    try {
      // DbService now handles reminder synchronization.
      await DbService.instance.setTaskDone(task.id, done);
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
        task.color.isNotEmpty ? _taskColor(task.color) : syncMintDark;
    final priorityColor = _priorityColor();

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
        ),
      ),
      onDismissed: (_) async {
        try {
          // DbService handles reminder cancellation.
          await DbService.instance.deleteTask(task.id);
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
        elevation: 1,
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 5,
          ),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 4,
                height: 45,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 5),
              Checkbox(
                activeColor: syncCoral,
                value: task.done,
                onChanged: (value) {
                  if (value != null) {
                    _changeDone(context, value);
                  }
                },
              ),
            ],
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _textColor(context),
                    decoration: task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (task.pinned)
                const Icon(
                  Icons.push_pin_rounded,
                  size: 16,
                  color: syncCoral,
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (details.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    details.join(' · '),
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
                    style: const TextStyle(
                      color: syncMintDark,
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
                    activeColor: syncMintDark,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: isDone,
                    title: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        color: _mutedColor(context),
                        decoration: isDone ? TextDecoration.lineThrough : null,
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
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (task.reminder)
                const Icon(
                  Icons.notifications_active_outlined,
                  size: 17,
                  color: syncMintDark,
                ),
              const SizedBox(height: 4),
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
            ],
          ),
          onTap: () => showTaskSheet(context, task: task),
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
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: _cardColor(context),
    builder: (_) => _TaskForm(task: task),
  );
}

class _TaskForm extends StatefulWidget {
  const _TaskForm({this.task});

  final Task? task;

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

    _date = task?.date ?? DateTime.now();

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
    if (_title.text.trim().isEmpty) {
      _showMessage('Please enter a task title.');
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
    final textColor = _textColor(context);
    final mutedColor = _mutedColor(context);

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
              activeTrackColor: syncMintDark,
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
              activeTrackColor: syncMintDark,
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
              secondary: const Icon(
                Icons.push_pin_outlined,
                color: syncCoral,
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
              activeTrackColor: syncMintDark,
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
              secondary: const Icon(
                Icons.notifications_active_outlined,
                color: syncMintDark,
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
                    selectedColor: syncMint.withValues(alpha: 0.55),
                    checkmarkColor: syncText,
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
                  backgroundColor: syncCoral,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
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
