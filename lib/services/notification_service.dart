import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  bool _initialized = false;

  static const int _maxRemindersPerTask = 10;

  // ----------------------------------------------------------
  // INITIALIZATION
  // ----------------------------------------------------------

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: android,
      iOS: ios,
    );

    await _plugin.initialize(settings);

    // Display incoming FCM messages while the app is open.
    FirebaseMessaging.onMessage.listen(_showRemoteMessage);

    _initialized = true;
  }

  // ----------------------------------------------------------
  // PERMISSIONS
  // ----------------------------------------------------------

  Future<void> requestPermission() async {
    await init();

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
  }

  // ----------------------------------------------------------
  // FIREBASE CLOUD MESSAGING
  // ----------------------------------------------------------

  /// Registers this app installation with FCM and returns its
  /// Firebase Installation ID (FID), not an FCM registration token.
  Future<String> getFcmInstallationId() async {
    await init();

    final installationIdFuture = _messaging.onRegistered.first;

    await _messaging.register();

    return installationIdFuture;
  }

  /// Receives Firebase Installation IDs when registration occurs.
  Stream<String> get onRegistered {
    return _messaging.onRegistered;
  }

  Stream<RemoteMessage> get onNotificationOpenedApp {
    return FirebaseMessaging.onMessageOpenedApp;
  }

  Future<RemoteMessage?> getInitialMessage() async {
    return _messaging.getInitialMessage();
  }

  // ----------------------------------------------------------
  // DISPLAY REMOTE NOTIFICATION
  // ----------------------------------------------------------

  Future<void> _showRemoteMessage(RemoteMessage message) async {
    final notification = message.notification;

    final title = notification?.title ??
        message.data['title']?.toString() ??
        'SyncPace Notification';

    final body = notification?.body ??
        message.data['body']?.toString() ??
        'You have a new notification.';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'syncpace_tasks',
        'Task Reminders',
        channelDescription: 'SyncPace task reminders and notifications',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      message.messageId?.hashCode ??
          DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title,
      body,
      details,
    );
  }

  // ----------------------------------------------------------
  // NOTIFICATION IDS
  // ----------------------------------------------------------

  int _notificationId(String taskId) {
    return _hashId(taskId);
  }

  int _reminderNotificationId(String taskId, int index) {
    return _hashId('$taskId::reminder::$index');
  }

  int _hashId(String value) {
    var hash = 0;

    for (final code in value.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }

    return hash;
  }

  // ----------------------------------------------------------
  // SCHEDULE TASK REMINDERS
  // ----------------------------------------------------------

  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required String dueDate,
    required String dueTime,
    List<int>? reminderMinutesBeforeList,
    bool isAllDay = false,
  }) async {
    await init();

    // Preserve the previous behavior for older callers.
    // If no reminder list is supplied, use 10 minutes.
    final reminders = reminderMinutesBeforeList == null
        ? <int>[10]
        : reminderMinutesBeforeList
            .where((minutes) => minutes >= 0)
            .toSet()
            .toList()
      ..sort();

    // An empty list means no reminders are wanted.
    await cancelTaskReminder(taskId);

    if (reminders.isEmpty) return;

    if (reminders.length > _maxRemindersPerTask) {
      throw Exception(
        'A task can have up to $_maxRemindersPerTask reminders.',
      );
    }

    final parsedDate = DateTime.tryParse(dueDate);

    if (parsedDate == null) {
      throw Exception('Invalid task date.');
    }

    DateTime deadline;

    if (isAllDay) {
      // All-day tasks use 9:00 AM as their reference time.
      deadline = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        9,
      );
    } else {
      final parsedTime = DateTime.tryParse('$dueDate $dueTime');

      if (parsedTime == null) {
        throw Exception('Invalid task time.');
      }

      deadline = parsedTime;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'syncpace_tasks',
        'Task Reminders',
        channelDescription: 'Reminders for your scheduled tasks',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final now = DateTime.now();

    for (var index = 0; index < reminders.length; index++) {
      final minutesBefore = reminders[index];

      final reminderTime = deadline.subtract(
        Duration(minutes: minutesBefore),
      );

      // Do not schedule notifications in the past.
      if (!reminderTime.isAfter(now)) {
        continue;
      }

      final scheduled = tz.TZDateTime.from(
        reminderTime,
        tz.local,
      );

      final notificationId = _reminderNotificationId(
        taskId,
        index,
      );

      final message = minutesBefore == 0
          ? '$title is due now.'
          : '$title is due in $minutesBefore minutes.';

      await _plugin.zonedSchedule(
        notificationId,
        'Upcoming Task',
        message,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  // ----------------------------------------------------------
  // CANCEL TASK REMINDERS
  // ----------------------------------------------------------

  Future<void> cancelTaskReminder(String taskId) async {
    await init();

    // Cancel the previous single-reminder notification ID
    // so notifications created by the older implementation
    // do not remain scheduled.
    await _plugin.cancel(_notificationId(taskId));

    // Cancel all reminder slots for this task.
    for (var index = 0; index < _maxRemindersPerTask; index++) {
      await _plugin.cancel(
        _reminderNotificationId(taskId, index),
      );
    }
  }

  // ----------------------------------------------------------
  // CANCEL ALL NOTIFICATIONS
  // ----------------------------------------------------------

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
