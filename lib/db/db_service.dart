import 'dart:async';
import 'dart:convert';

import 'package:cbl/cbl.dart';
import 'package:cbl_flutter/cbl_flutter.dart';
import 'package:crypto/crypto.dart';

import '../models.dart';
import '../services/notification_service.dart';

class DbService {
  DbService._();

  static final DbService instance = DbService._();

  static const String _databaseName = 'syncpace';

  late AsyncDatabase _db;
  late AsyncCollection _col;

  bool _initialized = false;
  Future<void>? _initializing;

  static Future<void> init() async {
    await instance._ensureInitialized();
  }

  Future<void> _initialize() async {
    if (_initialized) return;

    await CouchbaseLiteFlutter.init();

    _db = await Database.openAsync(_databaseName);
    _col = await _db.defaultCollection;

    _initialized = true;
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    _initializing ??= _initialize();

    try {
      await _initializing;
    } finally {
      if (!_initialized) {
        _initializing = null;
      }
    }
  }

  // ----------------------------------------------------------
  // DATABASE HELPERS
  // ----------------------------------------------------------

  Future<void> _put(String id, Json data) async {
    await _ensureInitialized();

    final document = MutableDocument.withId(id, {
      ...data,
      'id': id,
    });

    await _col.saveDocument(document);
  }

  Future<Json?> _get(String id) async {
    await _ensureInitialized();

    final document = await _col.document(id);

    if (document == null) return null;

    return {
      ...Map<String, Object?>.from(document.toPlainMap()),
      'id': id,
    };
  }

  Future<void> _delete(String id) async {
    await _ensureInitialized();

    final document = await _col.document(id);

    if (document != null) {
      await _col.deleteDocument(document);
    }
  }

  Future<List<Json>> _queryDocuments(String type) async {
    await _ensureInitialized();

    final query = await _db.createQuery(
      'SELECT * FROM _ WHERE type = \$type',
    );

    final parameters = Parameters()..setValue(type, name: 'type');

    await query.setParameters(parameters);

    final resultSet = await query.execute();
    final rows = await resultSet.allResults();

    return rows
        .map((row) {
          final data = row.toPlainMap();

          if (data.isEmpty) {
            return <String, Object?>{};
          }

          final value = data.values.first;

          if (value is! Map) {
            return <String, Object?>{};
          }

          return Map<String, Object?>.from(value);
        })
        .where((document) => document.isNotEmpty)
        .toList();
  }

  Stream<List<T>> _watch<T>(
    String type,
    String uid,
    T Function(Json) convert,
  ) async* {
    await _ensureInitialized();

    while (true) {
      final documents = await _queryDocuments(type);

      final filtered = documents
          .where((document) => document['uid'] == uid)
          .map(convert)
          .toList();

      yield filtered;

      await Future<void>.delayed(
        const Duration(seconds: 2),
      );
    }
  }

  String _userId(String username) {
    return 'user::${username.trim().toLowerCase()}';
  }

  String _hash(String username, String password) {
    final cleanUsername = username.trim().toLowerCase();
    final value = '$cleanUsername:$password';

    return sha256.convert(utf8.encode(value)).toString();
  }

  // ----------------------------------------------------------
  // LEGACY LOCAL AUTHENTICATION
  // ----------------------------------------------------------

  Future<Json> signUp(
    String username,
    String password,
    String avatar,
  ) async {
    await _ensureInitialized();

    final cleanUsername = username.trim();

    if (cleanUsername.length < 3) {
      throw Exception('Username must be at least 3 characters.');
    }

    if (password.length < 6) {
      throw Exception('Password must be at least 6 characters.');
    }

    final id = _userId(cleanUsername);
    final existing = await _get(id);

    if (existing != null) {
      throw Exception('Username is already registered.');
    }

    final user = <String, Object?>{
      'type': 'user',
      'username': cleanUsername,
      'displayName': cleanUsername,
      'passwordHash': _hash(cleanUsername, password),
      'avatar': avatar,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };

    await _put(id, user);

    return {
      ...user,
      'id': id,
    };
  }

  Future<Json> logIn(
    String username,
    String password,
  ) async {
    await _ensureInitialized();

    final cleanUsername = username.trim();
    final id = _userId(cleanUsername);

    final user = await _get(id);

    if (user == null || user['type'] != 'user') {
      throw Exception('Account not found.');
    }

    if (user['passwordHash'] != _hash(cleanUsername, password)) {
      throw Exception('Incorrect password.');
    }

    return {
      ...user,
      'id': id,
    };
  }

  // ----------------------------------------------------------
  // FIREBASE ACCOUNT LINKING
  // ----------------------------------------------------------

  Future<Json> getOrCreateFirebaseUser({
    required String firebaseUid,
    required String email,
    String? username,
    String avatar = 'male',
  }) async {
    await _ensureInitialized();

    if (firebaseUid.trim().isEmpty) {
      throw Exception('Firebase user ID is missing.');
    }

    final cleanEmail = email.trim().toLowerCase();
    final id = 'user::firebase_$firebaseUid';

    final existing = await _get(id);

    if (existing != null) {
      if (existing['firebaseUid'] != firebaseUid) {
        throw Exception(
          'A conflicting Couchbase user record was found.',
        );
      }

      return {
        ...existing,
        'id': id,
      };
    }

    final users = await _queryDocuments('user');

    for (final existingUser in users) {
      if (existingUser['firebaseUid'] == firebaseUid) {
        final existingId = existingUser['id'] as String?;

        if (existingId != null && existingId.isNotEmpty) {
          return {
            ...existingUser,
            'id': existingId,
          };
        }
      }
    }

    final cleanUsername = username?.trim().isNotEmpty == true
        ? username!.trim()
        : cleanEmail.split('@').first;

    final user = <String, Object?>{
      'type': 'user',
      'firebaseUid': firebaseUid,
      'email': cleanEmail,
      'username': cleanUsername,
      'displayName': cleanUsername,
      'avatar': avatar,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };

    await _put(id, user);

    return {
      ...user,
      'id': id,
    };
  }

  // ----------------------------------------------------------
  // SESSION
  // ----------------------------------------------------------

  Future<void> setSession(String uid) async {
    await _put('session::current', {
      'type': 'session',
      'uid': uid,
    });
  }

  Future<void> clearSession() async {
    await _delete('session::current');
  }

  Future<Json?> currentUser() async {
    final session = await _get('session::current');

    if (session == null) return null;

    final uid = session['uid'] as String?;

    if (uid == null) return null;

    return getUser(uid);
  }

  // ----------------------------------------------------------
  // USER PROFILE
  // ----------------------------------------------------------

  Future<Json?> getUser(String uid) async {
    final user = await _get(uid);

    if (user == null || user['type'] != 'user') {
      return null;
    }

    return {
      ...user,
      'id': uid,
    };
  }

  Future<void> updateProfile({
    required String uid,
    required String displayName,
    required String avatar,
  }) async {
    final user = await _get(uid);

    if (user == null || user['type'] != 'user') {
      throw Exception('User account not found.');
    }

    final updated = Map<String, Object?>.from(user);

    updated['displayName'] = displayName.trim();
    updated['avatar'] = avatar;
    updated['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(uid, updated);
  }

  // ----------------------------------------------------------
  // COLOR PREFERENCES
  // ----------------------------------------------------------

  Future<void> saveColor(String uid, int color) async {
    final previous = await _get('settings::$uid');

    await _put('settings::$uid', {
      ...?previous,
      'type': 'settings',
      'uid': uid,
      'color': color,
    });
  }

  Future<int?> loadColor(String uid) async {
    final settings = await _get('settings::$uid');

    if (settings == null) return null;

    return (settings['color'] as num?)?.toInt();
  }

  // ----------------------------------------------------------
  // USER PREFERENCES
  // ----------------------------------------------------------

  Future<UserPreferences> loadPreferences(String uid) async {
    final settings = await _get('settings::$uid');

    return UserPreferences.fromMap(settings);
  }

  Future<void> savePreferences({
    required String uid,
    required UserPreferences preferences,
  }) async {
    final previous = await _get('settings::$uid');

    await _put('settings::$uid', {
      ...?previous,
      'type': 'settings',
      'uid': uid,
      ...preferences.toMap(),
    });
  }

  // ----------------------------------------------------------
  // TASKS
  // ----------------------------------------------------------

  Future<List<Task>> tasksOnce(String uid) async {
    final documents = await _queryDocuments('task');

    return documents
        .where((document) => document['uid'] == uid)
        .map(Task.fromMap)
        .toList();
  }

  Stream<List<Task>> watchTasks(String uid) {
    return _watch('task', uid, Task.fromMap);
  }

  // ----------------------------------------------------------
  // TASK NOTIFICATION SYNCHRONIZATION
  // ----------------------------------------------------------

  Future<void> _syncTaskNotification(Json task) async {
    final taskId = task['id'] as String?;

    if (taskId == null || taskId.isEmpty) return;

    final notificationService = NotificationService.instance;

    if (task['done'] == true || task['reminder'] != true) {
      await notificationService.cancelTaskReminder(taskId);
      return;
    }

    final reminderList = task['reminderMinutesBeforeList'];

    final List<int> reminders;

    if (reminderList is List) {
      reminders = reminderList
          .whereType<num>()
          .map((value) => value.toInt())
          .where((value) => value >= 0)
          .toSet()
          .toList()
        ..sort();
    } else {
      final legacyReminder =
          (task['reminderMinutesBefore'] as num?)?.toInt() ?? 10;

      reminders = legacyReminder >= 0 ? [legacyReminder] : [];
    }

    await notificationService.scheduleTaskReminder(
      taskId: taskId,
      title: task['title'] as String? ?? 'Untitled task',
      dueDate: task['dueDate'] as String? ?? '',
      dueTime: task['dueTime'] as String? ?? '',
      reminderMinutesBeforeList: reminders,
      isAllDay: task['isAllDay'] == true,
    );
  }

  // ----------------------------------------------------------
  // SAVE TASK
  // ----------------------------------------------------------

  Future<void> saveTask({
    String? id,
    required String uid,
    required String title,
    required String subject,
    required String dueDate,
    required String dueTime,
    required String priority,
    required bool reminder,
    required bool done,
    String description = '',
    bool isAllDay = false,
    String startTime = '',
    String endTime = '',
    String repeat = 'Never',
    List<String> subtasks = const [],
    String color = 'Mint',
    bool pinned = false,
    int reminderMinutesBefore = 10,
    List<int>? reminderMinutesBeforeList,
  }) async {
    final taskId =
        id ?? 'task::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(taskId);

    final previousReminders = previous?['reminderMinutesBeforeList'];

    final reminders = reminderMinutesBeforeList ??
        (previousReminders is List
            ? previousReminders
                .whereType<num>()
                .map((value) => value.toInt())
                .where((value) => value >= 0)
                .toList()
            : <int>[]);

    final cleanReminders =
        reminders.where((value) => value >= 0).toSet().toList()..sort();

    final task = <String, Object?>{
      'type': 'task',
      'id': taskId,
      'uid': uid,
      'title': title.trim(),
      'subject': subject.trim(),
      'dueDate': dueDate,
      'dueTime': dueTime,
      'priority': priority,
      'reminder': reminder,
      'done': done,
      'description': description.trim(),
      'isAllDay': isAllDay,
      'startTime': startTime,
      'endTime': endTime,
      'repeat': repeat,
      'recurrenceRootId': previous?['recurrenceRootId'] ?? taskId,
      'subtasks': subtasks,
      'color': color,
      'pinned': pinned,
      'reminderMinutesBefore': reminderMinutesBefore,
      'reminderMinutesBeforeList': cleanReminders,
      'createdAt':
          previous?['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };

    await _put(taskId, task);

    await _syncTaskNotification(task);
  }

  // ----------------------------------------------------------
  // TASK RECURRENCE
  // ----------------------------------------------------------

  String _formatRecurrenceDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  DateTime? _nextRecurrenceDate(
    String dueDate,
    String repeat,
  ) {
    final current = DateTime.tryParse(dueDate);

    if (current == null) return null;

    switch (repeat.trim().toLowerCase()) {
      case 'daily':
      case 'every day':
        return current.add(const Duration(days: 1));

      case 'weekly':
      case 'every week':
        return current.add(const Duration(days: 7));

      case 'monthly':
      case 'every month':
        final nextMonth = current.month == 12
            ? DateTime(current.year + 1, 1, 1)
            : DateTime(current.year, current.month + 1, 1);

        final lastDay = DateTime(
          nextMonth.year,
          nextMonth.month + 1,
          0,
        ).day;

        return DateTime(
          nextMonth.year,
          nextMonth.month,
          current.day > lastDay ? lastDay : current.day,
        );

      default:
        return null;
    }
  }

  Future<void> _createNextOccurrence(Json task) async {
    final repeat = task['repeat'] as String? ?? 'Never';

    final nextDate = _nextRecurrenceDate(
      task['dueDate'] as String? ?? '',
      repeat,
    );

    if (nextDate == null) return;

    final uid = task['uid'] as String?;
    final currentId = task['id'] as String?;

    if (uid == null || currentId == null) return;

    final rootId = task['recurrenceRootId'] as String? ?? currentId;
    final formattedDate = _formatRecurrenceDate(nextDate);

    final nextId = 'task::${uid}_${rootId}_$formattedDate';

    if (await _get(nextId) != null) return;

    final nextTask = Map<String, Object?>.from(task)
      ..remove('createdAt')
      ..remove('updatedAt')
      ..remove('done');

    nextTask['id'] = nextId;
    nextTask['uid'] = uid;
    nextTask['type'] = 'task';
    nextTask['recurrenceRootId'] = rootId;
    nextTask['dueDate'] = formattedDate;
    nextTask['done'] = false;
    nextTask['createdAt'] = DateTime.now().millisecondsSinceEpoch;
    nextTask['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(nextId, nextTask);

    await _syncTaskNotification(nextTask);
  }

  // ----------------------------------------------------------
  // COMPLETE / RESTORE TASK
  // ----------------------------------------------------------

  Future<void> setTaskDone(
    String id,
    bool done,
  ) async {
    final task = await _get(id);

    if (task == null) return;

    final wasDone = task['done'] == true;

    task['done'] = done;
    task['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(id, task);

    if (done) {
      await NotificationService.instance.cancelTaskReminder(id);
    } else {
      await _syncTaskNotification(task);
    }

    if (done && !wasDone) {
      await _createNextOccurrence(task);
    }
  }

  // ----------------------------------------------------------
  // DELETE TASK
  // ----------------------------------------------------------

  Future<void> deleteTask(String id) async {
    await NotificationService.instance.cancelTaskReminder(id);
    await _delete(id);
  }

  // ----------------------------------------------------------
  // NOTES
  // ----------------------------------------------------------

  Future<List<Note>> notesOnce(String uid) async {
    final documents = await _queryDocuments('note');

    return documents
        .where((document) => document['uid'] == uid)
        .map(Note.fromMap)
        .toList();
  }

  Stream<List<Note>> watchNotes(String uid) {
    return _watch('note', uid, Note.fromMap);
  }

  Future<void> saveNote({
    String? id,
    required String uid,
    required String title,
    required String body,
  }) async {
    final noteId =
        id ?? 'note::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(noteId);

    await _put(noteId, {
      'type': 'note',
      'id': noteId,
      'uid': uid,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt':
          previous?['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteNote(String id) async {
    await _delete(id);
  }

  // ----------------------------------------------------------
  // WELLNESS CHECK-INS
  // ----------------------------------------------------------

  Future<List<CheckIn>> checkInsOnce(String uid) async {
    final documents = await _queryDocuments('checkin');

    return documents
        .where((document) => document['uid'] == uid)
        .map(CheckIn.fromMap)
        .toList();
  }

  Stream<List<CheckIn>> watchCheckIns(String uid) {
    return _watch('checkin', uid, CheckIn.fromMap);
  }

  Future<void> saveCheckIn({
    String? id,
    required String uid,
    required String mood,
    required int stress,
    required String note,
  }) async {
    final checkInId =
        id ?? 'checkin::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(checkInId);

    await _put(checkInId, {
      'type': 'checkin',
      'id': checkInId,
      'uid': uid,
      'mood': mood,
      'stress': stress,
      'note': note.trim(),
      'createdAt':
          previous?['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteCheckIn(String id) async {
    await _delete(id);
  }

  // ----------------------------------------------------------
  // FOCUS LOGS
  // ----------------------------------------------------------

  Future<void> saveFocusLog({
    required String uid,
    required int minutes,
    String sessionType = 'focus',
    bool completed = true,
  }) async {
    final id = 'focus::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    await _put(id, {
      'type': 'focuslog',
      'id': id,
      'uid': uid,
      'minutes': minutes,
      'sessionType': sessionType,
      'completed': completed,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<FocusLog>> focusLogsOnce(String uid) async {
    final documents = await _queryDocuments('focuslog');

    return documents
        .where((document) => document['uid'] == uid)
        .map(FocusLog.fromMap)
        .toList();
  }

  // ----------------------------------------------------------
  // DATABASE INFORMATION
  // ----------------------------------------------------------

  Future<int> docCount() async {
    final users = await _queryDocuments('user');
    final tasks = await _queryDocuments('task');
    final notes = await _queryDocuments('note');
    final checkIns = await _queryDocuments('checkin');
    final focusLogs = await _queryDocuments('focuslog');

    return users.length +
        tasks.length +
        notes.length +
        checkIns.length +
        focusLogs.length;
  }
}
