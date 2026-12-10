import 'package:material_ui/material_ui.dart';
import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../models.dart';
import '../../ui/sync_ui.dart';
import '../profile/notes_profile.dart';
import '../library/notes_dashboard.dart';
import '../tools/tools.dart';
import '../notifications/notification_inbox.dart';

part 'home_dashboard.dart';
part 'planner_dashboard.dart';
part 'task_widgets.dart';
part 'auto_adjust.dart';

// ==========================================================
// LEGACY COLOR COMPATIBILITY
// ==========================================================

// These names are retained because the dashboard part files
// still reference them. Their values now match the new palette.

const Color syncMint = Color(0xFFE3F1EA);
const Color syncMintDark = Color(0xFFB9A4D0);
const Color syncCream = Color(0xFFFFFFFF);
const Color syncCoral = Color(0xFFA98FAF);
const Color syncText = Color(0xFF1F2A25);
const Color syncMuted = Color(0xFF55635B);

// Task label colors are intentionally preserved as semantic
// user-selectable colors. They are not general UI theme colors.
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
// THEME-AWARE HELPERS
// ==========================================================
// THEME-AWARE HELPERS
// ==========================================================

Color _cardColor(BuildContext context) => context.syncCard;

Color _textColor(BuildContext context) => context.syncInk;

Color _mutedColor(BuildContext context) => context.syncSubtle;

// Foreground color for text and icons placed on accent backgrounds.
Color _onAccentColor(BuildContext context) {
  return context.isSyncDark ? const Color(0xFF211D2B) : const Color(0xFFFFFFFF);
}

Color _taskColor(String value) {
  try {
    final cleaned = value.replaceAll('#', '');
    final hex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    return Color(int.parse(hex, radix: 16));
  } catch (_) {
    return taskColors.first;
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

  void _openTaskCollection(String collection) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PlannerTaskCollectionScreen(
          collection: collection,
        ),
      ),
    );
  }

  void _goToTab(int index) {
    if (index < 0 || index > 4) return;
    setState(() => _index = index);
  }

  Widget _floatingNavItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _index == index;
    final selectedColor =
        context.isSyncDark ? context.syncCard2 : const Color(0xFFF0F1F2);

    return Expanded(
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () => _goToTab(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              height: 50,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: selected ? selectedColor : Colors.transparent,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(
                icon,
                size: 26,
                color: context.syncInk,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      ProfileTab(
        onOpenTaskCollection: _openTaskCollection,
      ),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ForestTabBackground(
        child: SafeArea(
          child: IndexedStack(
            index: _index,
            children: tabs,
          ),
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: context.isSyncDark ? context.syncCard : Colors.white,
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: context.syncLine),
                boxShadow: [
                  BoxShadow(
                    color: Color.fromRGBO(
                      0,
                      0,
                      0,
                      context.isSyncDark ? 0.24 : 0.10,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _floatingNavItem(
                    context,
                    index: 0,
                    icon: Icons.home_rounded,
                    label: 'Home',
                  ),
                  _floatingNavItem(
                    context,
                    index: 1,
                    icon: Icons.calendar_month_rounded,
                    label: 'Planner',
                  ),
                  _floatingNavItem(
                    context,
                    index: 2,
                    icon: Icons.timer_rounded,
                    label: 'Focus',
                  ),
                  _floatingNavItem(
                    context,
                    index: 3,
                    icon: Icons.bar_chart_rounded,
                    label: 'Progress',
                  ),
                  _floatingNavItem(
                    context,
                    index: 4,
                    icon: Icons.person_rounded,
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Shared forest background for the four secondary navigation tabs.
class ForestTabBackground extends StatelessWidget {
  const ForestTabBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // LIGHT MODE: clean solid light background. No forest image.
    if (!isDark) {
      return ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: child,
      );
    }

    // DARK MODE: Deep Forest background with a dark readability overlay.
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/syncpace_forest_background.png',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(
              color: Color(0xFF121A16),
            );
          },
        ),
        const ColoredBox(
          color: Color(0x99081710),
        ),
        child,
      ],
    );
  }
}
