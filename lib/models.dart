typedef Json = Map<String, Object?>;

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

const monthNames = [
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

String prettyDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;

  return '${monthNames[d.month - 1]} ${d.day}, ${d.year}';
}

// ----------------------------------------------------------
// USER PROFILE
// ----------------------------------------------------------

class UserProfile {
  UserProfile({
    required this.uid,
    required this.username,
    required this.displayName,
    required this.avatar,
  });

  final String uid;
  final String username;
  final String displayName;
  final String avatar;

  factory UserProfile.fromMap(Json m) {
    return UserProfile(
      uid: (m['id'] as String?) ?? '',
      username: (m['username'] as String?) ?? '',
      displayName:
          (m['displayName'] as String?) ?? (m['username'] as String? ?? ''),
      avatar: (m['avatar'] as String?) ?? 'male',
    );
  }
}

// ----------------------------------------------------------
// TASK
// ----------------------------------------------------------

class Task {
  Task({
    required this.id,
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.dueTime,
    required this.priority,
    required this.reminder,
    required this.done,
    this.description = '',
    this.isAllDay = false,
    this.startTime = '',
    this.endTime = '',
    this.repeat = 'Never',
    this.subtasks = const [],
    this.color = 'Mint',
    this.pinned = false,
    this.reminderMinutesBefore = 10,
    this.reminderMinutesBeforeList = const [],
  });

  final String id;
  final String title;
  final String subject;
  final String dueDate;
  final String dueTime;
  final String priority;
  final bool reminder;
  final bool done;

  final String description;
  final bool isAllDay;
  final String startTime;
  final String endTime;
  final String repeat;

  // Existing subtask format is preserved:
  // '[ ] Read chapter'
  // '[x] Finish assignment'
  final List<String> subtasks;

  final String color;
  final bool pinned;

  // Legacy single-reminder field.
  final int reminderMinutesBefore;

  // New field supporting multiple reminder intervals.
  final List<int> reminderMinutesBeforeList;

  // Returns all configured reminder intervals.
  // Falls back to the legacy reminder field for older records.
  List<int> get reminderIntervals {
    if (reminderMinutesBeforeList.isNotEmpty) {
      return reminderMinutesBeforeList;
    }

    return [reminderMinutesBefore];
  }

  factory Task.fromMap(Json m) {
    final rawSubtasks = m['subtasks'];
    final rawReminders = m['reminderMinutesBeforeList'];

    final subtasks = rawSubtasks is List
        ? rawSubtasks.map((item) => item.toString()).toList()
        : <String>[];

    final reminders = rawReminders is List
        ? rawReminders
            .whereType<num>()
            .map((item) => item.toInt())
            .where((item) => item >= 0)
            .toList()
        : <int>[];

    return Task(
      id: (m['id'] as String?) ?? '',
      title: (m['title'] as String?) ?? '',
      subject: (m['subject'] as String?) ?? '',
      dueDate: (m['dueDate'] as String?) ?? '',
      dueTime: (m['dueTime'] as String?) ?? '',
      priority: (m['priority'] as String?) ?? 'Medium',
      reminder: (m['reminder'] as bool?) ?? false,
      done: (m['done'] as bool?) ?? false,
      description: (m['description'] as String?) ?? '',
      isAllDay: (m['isAllDay'] as bool?) ?? false,
      startTime: (m['startTime'] as String?) ?? '',
      endTime: (m['endTime'] as String?) ?? '',
      repeat: (m['repeat'] as String?) ?? 'Never',
      subtasks: subtasks,
      color: (m['color'] as String?) ?? 'Mint',
      pinned: (m['pinned'] as bool?) ?? false,
      reminderMinutesBefore:
          (m['reminderMinutesBefore'] as num?)?.toInt() ?? 10,
      reminderMinutesBeforeList: reminders,
    );
  }

  DateTime get date => DateTime.tryParse(dueDate) ?? DateTime.now();

  int get completedSubtasks =>
      subtasks.where((item) => item.startsWith('[x] ')).length;

  int get totalSubtasks => subtasks.length;

  double get subtaskProgress {
    if (subtasks.isEmpty) return 0;

    return completedSubtasks / totalSubtasks;
  }
}

// ----------------------------------------------------------
// NOTE
// ----------------------------------------------------------

class Note {
  Note({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final int updatedAt;

  factory Note.fromMap(Json m) => Note(
        id: (m['id'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        body: (m['body'] as String?) ?? '',
        updatedAt: (m['updatedAt'] as num?)?.toInt() ?? 0,
      );
}

// ----------------------------------------------------------
// WELLNESS CHECK-IN
// ----------------------------------------------------------

class CheckIn {
  CheckIn({
    required this.id,
    required this.mood,
    required this.stress,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String mood;
  final String note;
  final int stress;
  final int createdAt;

  factory CheckIn.fromMap(Json m) => CheckIn(
        id: (m['id'] as String?) ?? '',
        mood: (m['mood'] as String?) ?? '',
        stress: (m['stress'] as num?)?.toInt() ?? 0,
        note: (m['note'] as String?) ?? '',
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
      );
}

// ----------------------------------------------------------
// FOCUS LOG
// ----------------------------------------------------------

class FocusLog {
  FocusLog({
    required this.minutes,
    required this.createdAt,
    this.sessionType = 'focus',
    this.completed = true,
  });

  final int minutes;
  final int createdAt;
  final String sessionType;
  final bool completed;

  factory FocusLog.fromMap(Json m) => FocusLog(
        minutes: (m['minutes'] as num?)?.toInt() ?? 0,
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        sessionType: (m['sessionType'] as String?) ?? 'focus',
        completed: (m['completed'] as bool?) ?? true,
      );
}

// ----------------------------------------------------------
// USER PREFERENCES
// ----------------------------------------------------------

class UserPreferences {
  const UserPreferences({
    this.studyGoalMinutes = 240,
    this.dailyStudyLimitMinutes = 360,
    this.restGoalMinutes = 480,
    this.focusDuration = 25,
    this.breakDuration = 5,
    this.longBreakDuration = 15,
    this.darkMode = false,
  });

  // Daily target for productive study time.
  final int studyGoalMinutes;

  // Maximum preferred study time per day.
  final int dailyStudyLimitMinutes;

  // Daily rest target, expressed in minutes.
  // Default: 480 minutes (8 hours).
  final int restGoalMinutes;

  final int focusDuration;
  final int breakDuration;
  final int longBreakDuration;
  final bool darkMode;

  factory UserPreferences.fromMap(Json? map) {
    if (map == null) {
      return const UserPreferences();
    }

    return UserPreferences(
      studyGoalMinutes: (map['studyGoalMinutes'] as num?)?.toInt() ?? 240,
      dailyStudyLimitMinutes:
          (map['dailyStudyLimitMinutes'] as num?)?.toInt() ?? 360,
      restGoalMinutes: (map['restGoalMinutes'] as num?)?.toInt() ?? 480,
      focusDuration: (map['focusDuration'] as num?)?.toInt() ?? 25,
      breakDuration: (map['breakDuration'] as num?)?.toInt() ?? 5,
      longBreakDuration: (map['longBreakDuration'] as num?)?.toInt() ?? 15,
      darkMode: (map['darkMode'] as bool?) ?? false,
    );
  }

  Json toMap() => {
        'studyGoalMinutes': studyGoalMinutes,
        'dailyStudyLimitMinutes': dailyStudyLimitMinutes,
        'restGoalMinutes': restGoalMinutes,
        'focusDuration': focusDuration,
        'breakDuration': breakDuration,
        'longBreakDuration': longBreakDuration,
        'darkMode': darkMode,
      };

  UserPreferences copyWith({
    int? studyGoalMinutes,
    int? dailyStudyLimitMinutes,
    int? restGoalMinutes,
    int? focusDuration,
    int? breakDuration,
    int? longBreakDuration,
    bool? darkMode,
  }) {
    return UserPreferences(
      studyGoalMinutes: studyGoalMinutes ?? this.studyGoalMinutes,
      dailyStudyLimitMinutes:
          dailyStudyLimitMinutes ?? this.dailyStudyLimitMinutes,
      restGoalMinutes: restGoalMinutes ?? this.restGoalMinutes,
      focusDuration: focusDuration ?? this.focusDuration,
      breakDuration: breakDuration ?? this.breakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      darkMode: darkMode ?? this.darkMode,
    );
  }
}
