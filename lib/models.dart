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
    this.email = '',
    this.role = 'client',
  });

  final String uid;
  final String username;
  final String displayName;
  final String avatar;
  final String email;

  // Profile classification only.
  // Never use this local value as proof of Admin authorization.
  final String role;

  factory UserProfile.fromMap(Json m) {
    return UserProfile(
      uid: (m['id'] as String?) ?? '',
      username: (m['username'] as String?) ?? '',
      displayName:
          (m['displayName'] as String?) ?? (m['username'] as String? ?? ''),
      avatar: (m['avatar'] as String?) ?? 'male',
      email: (m['email'] as String?) ?? '',
      role: (m['role'] as String?) ?? 'client',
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
    this.archivedAt,
    this.deletedAt,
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

  // Planner task organization states.
  // Null means the task is not archived or in Recently Deleted.
  final int? archivedAt;
  final int? deletedAt;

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
      archivedAt: (m['archivedAt'] as num?)?.toInt(),
      deletedAt: (m['deletedAt'] as num?)?.toInt(),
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
    this.isArchived = false,
    this.folderId,
    this.deletedAt,
    this.fontSize = 14,
    this.paragraphAlignment = 'left',
    this.isLocked = false,
    this.attachments = const [],
    this.checklist = const [],
    this.highlights = const [],
  });

  final String id;
  final String title;
  final String body;
  final int updatedAt;

  final bool isArchived;
  final String? folderId;
  final int? deletedAt;
  final double fontSize;
  final String paragraphAlignment;
  final bool isLocked;
  final List<Json> attachments;
  final List<Json> checklist;
  final List<Json> highlights;

  factory Note.fromMap(Json m) => Note(
        id: (m['id'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        body: (m['body'] as String?) ?? '',
        updatedAt: (m['updatedAt'] as num?)?.toInt() ?? 0,
        isArchived: m['isArchived'] == true,
        folderId: m['folderId'] as String?,
        deletedAt: (m['deletedAt'] as num?)?.toInt(),
        fontSize: (m['fontSize'] as num?)?.toDouble() ?? 14,
        paragraphAlignment: (m['paragraphAlignment'] as String?) ?? 'left',
        isLocked: m['isLocked'] == true,
        attachments: ((m['attachments'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, Object?>.from(item))
            .toList(),
        checklist: ((m['checklist'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, Object?>.from(item))
            .toList(),
        highlights: ((m['highlights'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, Object?>.from(item))
            .toList(),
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
class NotificationRecord {
  NotificationRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final int createdAt;
  final bool isRead;

  factory NotificationRecord.fromMap(Json m) => NotificationRecord(
        id: (m['id'] as String?) ?? '',
        title: (m['title'] as String?) ?? 'Notification',
        body: (m['body'] as String?) ?? '',
        category: (m['category'] as String?) ?? 'general',
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        isRead: (m['isRead'] as bool?) ?? false,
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
    this.appearanceMode = 'light',
    this.colorTheme = 'deepForest',
    this.examName = '',
    this.examDate = '',
    this.notificationsEnabled = true,
    this.focusNotificationsEnabled = true,
    this.taskNotificationsEnabled = true,
    this.focusSound = 'default',
    this.taskSound = 'default',
    this.notificationVibration = true,
    this.defaultNoteFontSize = 14,
    this.defaultNoteAlignment = 'left',
  });

  final int studyGoalMinutes;
  final int dailyStudyLimitMinutes;
  final int restGoalMinutes;
  final int focusDuration;
  final int breakDuration;
  final int longBreakDuration;

  // Legacy compatibility.
  final bool darkMode;

  // New theme preferences.
  final String appearanceMode;
  final String colorTheme;

  final String examName;
  final String examDate;

  final bool notificationsEnabled;
  final bool focusNotificationsEnabled;
  final bool taskNotificationsEnabled;
  final String focusSound;
  final String taskSound;
  final bool notificationVibration;
  final int defaultNoteFontSize;
  final String defaultNoteAlignment;

  factory UserPreferences.fromMap(Json? map) {
    if (map == null) return const UserPreferences();

    final legacyDarkMode = (map['darkMode'] as bool?) ?? false;
    final savedAppearance = map['appearanceMode'] as String?;

    final appearance = savedAppearance ?? (legacyDarkMode ? 'dark' : 'light');

    final validAppearance =
        const ['light', 'dark', 'system'].contains(appearance)
            ? appearance
            : 'light';

    return UserPreferences(
      studyGoalMinutes: (map['studyGoalMinutes'] as num?)?.toInt() ?? 240,
      dailyStudyLimitMinutes:
          (map['dailyStudyLimitMinutes'] as num?)?.toInt() ?? 360,
      restGoalMinutes: (map['restGoalMinutes'] as num?)?.toInt() ?? 480,
      focusDuration: (map['focusDuration'] as num?)?.toInt() ?? 25,
      breakDuration: (map['breakDuration'] as num?)?.toInt() ?? 5,
      longBreakDuration: (map['longBreakDuration'] as num?)?.toInt() ?? 15,
      darkMode: validAppearance == 'dark',
      appearanceMode: validAppearance,
      colorTheme: (map['colorTheme'] as String?) ?? 'deepForest',
      examName: (map['examName'] as String?) ?? '',
      examDate: (map['examDate'] as String?) ?? '',
      notificationsEnabled: (map['notificationsEnabled'] as bool?) ?? true,
      focusNotificationsEnabled:
          (map['focusNotificationsEnabled'] as bool?) ?? true,
      taskNotificationsEnabled:
          (map['taskNotificationsEnabled'] as bool?) ?? true,
      focusSound:
          (map['focusSound'] as String?) == 'silent' ? 'silent' : 'default',
      taskSound:
          (map['taskSound'] as String?) == 'silent' ? 'silent' : 'default',
      notificationVibration: (map['notificationVibration'] as bool?) ?? true,
      defaultNoteFontSize:
          ((map['defaultNoteFontSize'] as num?)?.toInt() ?? 14).clamp(12, 24),
      defaultNoteAlignment: const ['left', 'center', 'right', 'justify']
              .contains(map['defaultNoteAlignment'])
          ? map['defaultNoteAlignment'] as String
          : 'left',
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
        'appearanceMode': appearanceMode,
        'colorTheme': colorTheme,
        'examName': examName,
        'examDate': examDate,
        'notificationsEnabled': notificationsEnabled,
        'focusNotificationsEnabled': focusNotificationsEnabled,
        'taskNotificationsEnabled': taskNotificationsEnabled,
        'focusSound': focusSound,
        'taskSound': taskSound,
        'notificationVibration': notificationVibration,
        'defaultNoteFontSize': defaultNoteFontSize,
        'defaultNoteAlignment': defaultNoteAlignment,
      };

  UserPreferences copyWith({
    int? studyGoalMinutes,
    int? dailyStudyLimitMinutes,
    int? restGoalMinutes,
    int? focusDuration,
    int? breakDuration,
    int? longBreakDuration,
    bool? darkMode,
    String? appearanceMode,
    String? colorTheme,
    String? examName,
    String? examDate,
    bool? notificationsEnabled,
    bool? focusNotificationsEnabled,
    bool? taskNotificationsEnabled,
    String? focusSound,
    String? taskSound,
    bool? notificationVibration,
    int? defaultNoteFontSize,
    String? defaultNoteAlignment,
  }) {
    final nextAppearance = appearanceMode ??
        (darkMode == null
            ? this.appearanceMode
            : darkMode
                ? 'dark'
                : 'light');

    return UserPreferences(
      studyGoalMinutes: studyGoalMinutes ?? this.studyGoalMinutes,
      dailyStudyLimitMinutes:
          dailyStudyLimitMinutes ?? this.dailyStudyLimitMinutes,
      restGoalMinutes: restGoalMinutes ?? this.restGoalMinutes,
      focusDuration: focusDuration ?? this.focusDuration,
      breakDuration: breakDuration ?? this.breakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      darkMode: nextAppearance == 'dark',
      appearanceMode: nextAppearance,
      colorTheme: colorTheme ?? this.colorTheme,
      examName: examName ?? this.examName,
      examDate: examDate ?? this.examDate,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      focusNotificationsEnabled:
          focusNotificationsEnabled ?? this.focusNotificationsEnabled,
      taskNotificationsEnabled:
          taskNotificationsEnabled ?? this.taskNotificationsEnabled,
      focusSound: focusSound ?? this.focusSound,
      taskSound: taskSound ?? this.taskSound,
      notificationVibration:
          notificationVibration ?? this.notificationVibration,
      defaultNoteFontSize:
          (defaultNoteFontSize ?? this.defaultNoteFontSize).clamp(12, 24),
      defaultNoteAlignment: const ['left', 'center', 'right', 'justify']
              .contains(defaultNoteAlignment)
          ? defaultNoteAlignment!
          : this.defaultNoteAlignment,
    );
  }
}
