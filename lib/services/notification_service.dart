import 'package:flutter_timezone/flutter_timezone.dart';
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

  bool _notificationsEnabled = true;
  bool _focusEnabled = true;
  bool _tasksEnabled = true;
  String _focusSound = 'default';
  String _taskSound = 'default';
  bool _vibrationEnabled = true;

  static const int _maxRemindersPerTask = 10;
  static const int focusCompletionNotificationId = 999998;

  void configurePreferences({
    required bool notificationsEnabled,
    required bool focusNotificationsEnabled,
    required bool taskNotificationsEnabled,
    required String focusSound,
    required String taskSound,
    required bool notificationVibration,
  }) {
    _notificationsEnabled = notificationsEnabled;
    _focusEnabled = focusNotificationsEnabled;
    _tasksEnabled = taskNotificationsEnabled;
    _focusSound = focusSound == 'silent' ? 'silent' : 'default';
    _taskSound = taskSound == 'silent' ? 'silent' : 'default';
    _vibrationEnabled = notificationVibration;
  }

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    final String timezoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneName));

    const android = AndroidInitializationSettings('@drawable/syncpace_eco_icon');

    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(settings);

    FirebaseMessaging.onMessage.listen(_showRemoteMessage);

    _initialized = true;
  }

  Future<bool> areNotificationsAllowed() async {
    await init();

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      return await androidPlugin.areNotificationsEnabled() ?? false;
    }

    final settings = await _messaging.getNotificationSettings();

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<bool> requestPermission() async {
    await init();

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();

      final canScheduleExact =
          await androidPlugin.canScheduleExactNotifications() ?? false;

      if (!canScheduleExact) {
        await androidPlugin.requestExactAlarmsPermission();
      }
    }

    return areNotificationsAllowed();
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }

    final canScheduleExact =
        await androidPlugin.canScheduleExactNotifications() ?? false;

    return canScheduleExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<String> getFcmInstallationId() async {
    await init();

    final installationIdFuture = _messaging.onRegistered.first;
    await _messaging.register();

    return installationIdFuture;
  }

  Stream<String> get onRegistered => _messaging.onRegistered;

  Stream<RemoteMessage> get onNotificationOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  Future<RemoteMessage?> getInitialMessage() async {
    return _messaging.getInitialMessage();
  }

  NotificationDetails _details({
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String sound,
  }) {
    final playSound = sound != 'silent';

    return NotificationDetails(
      android: AndroidNotificationDetails(
        '${channelId}_${playSound ? 'default' : 'silent'}_${_vibrationEnabled ? 'vibrate' : 'no_vibrate'}',
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: playSound,
        enableVibration: _vibrationEnabled,
      ),
      iOS: DarwinNotificationDetails(
        presentSound: playSound,
      ),
    );
  }

  Future<bool> testNotification({
    String? sound,
    bool? vibration,
  }) async {
    await init();

    if (!_notificationsEnabled || !await areNotificationsAllowed()) {
      return false;
    }

    final previousVibration = _vibrationEnabled;
    if (vibration != null) _vibrationEnabled = vibration;

    try {
      await _plugin.show(
        999999,
        'SyncPace Test',
        'Your notifications are working!',
        _details(
          channelId: 'syncpace_test',
          channelName: 'Notification Test',
          channelDescription: 'Testing SyncPace notifications',
          sound: sound ?? 'default',
        ),
      );

      return true;
    } finally {
      _vibrationEnabled = previousVibration;
    }
  }

  Future<void> _showRemoteMessage(RemoteMessage message) async {
    if (!_notificationsEnabled || !_tasksEnabled) return;

    final notification = message.notification;

    final title = notification?.title ??
        message.data['title']?.toString() ??
        'SyncPace Notification';

    final body = notification?.body ??
        message.data['body']?.toString() ??
        'You have a new notification.';

    await _plugin.show(
      message.messageId?.hashCode ??
          DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title,
      body,
      _details(
        channelId: 'syncpace_remote_tasks',
        channelName: 'Task Notifications',
        channelDescription: 'SyncPace task notifications',
        sound: _taskSound,
      ),
    );
  }

  int _notificationId(String taskId) => _hashId(taskId);

  int _reminderNotificationId(String taskId, int index) =>
      _hashId('$taskId::reminder::$index');

  int _overdueNotificationId(String taskId) =>
      _hashId('$taskId::overdue');

  int _hashId(String value) {
    var hash = 0;

    for (final code in value.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }

    return hash;
  }

  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required String dueDate,
    required String dueTime,
    List<int>? reminderMinutesBeforeList,
    bool isAllDay = false,
    bool overdueAlreadyHandled = false,
  }) async {
    await init();

    if (!_notificationsEnabled || !_tasksEnabled) {
      await cancelTaskReminder(taskId);
      return;
    }

    final reminders = reminderMinutesBeforeList == null
        ? <int>[10]
        : reminderMinutesBeforeList
            .where((minutes) => minutes >= 0)
            .toSet()
            .toList()
      ..sort();

    await cancelTaskReminder(taskId);


    if (reminders.length > _maxRemindersPerTask) {
      throw Exception(
        'A task can have up to $_maxRemindersPerTask reminders.',
      );
    }

    final parsedDate = DateTime.tryParse(dueDate);
    if (parsedDate == null) throw Exception('Invalid task date.');

    DateTime deadline;

    if (isAllDay) {
      deadline = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        9,
      );
    } else {
      final parsedTime = DateTime.tryParse('$dueDate $dueTime');
      if (parsedTime == null) throw Exception('Invalid task time.');
      deadline = parsedTime;
    }

    final details = _details(
      channelId: 'syncpace_tasks',
      channelName: 'Task Reminders',
      channelDescription: 'Reminders for your scheduled tasks',
      sound: _taskSound,
    );

    final now = DateTime.now();

    // Schedule the deadline alert or catch up on an already-overdue task.
    if (deadline.isAfter(now)) {
      await _plugin.zonedSchedule(
        _overdueNotificationId(taskId),
        'Overdue Task',
        '$title is now overdue. Please review or complete this task.',
        tz.TZDateTime.from(deadline, tz.local),
        details,
        androidScheduleMode: await _scheduleMode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else if (!overdueAlreadyHandled) {
      await _plugin.show(
        _overdueNotificationId(taskId),
        'Overdue Task',
        '$title is already overdue. Please review or complete this task.',
        details,
      );
    }

    for (var index = 0; index < reminders.length; index++) {
      final minutesBefore = reminders[index];

      final reminderTime = deadline.subtract(
        Duration(minutes: minutesBefore),
      );

      if (!reminderTime.isAfter(now)) continue;

      final scheduled = tz.TZDateTime.from(reminderTime, tz.local);
      final notificationId = _reminderNotificationId(taskId, index);

      final message = minutesBefore == 0
          ? '$title is due now.'
          : '$title is due in $minutesBefore minutes.';

      await _plugin.zonedSchedule(
        notificationId,
        'Upcoming Task',
        message,
        scheduled,
        details,
        androidScheduleMode: await _scheduleMode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> scheduleTimerCompletion({
    required DateTime endTime,
    required String mode,
  }) async {
    await init();

    await cancelFocusCompletion();

    if (!_notificationsEnabled || !_focusEnabled) return;
    if (!endTime.isAfter(DateTime.now())) return;

    final String title;
    final String body;

    switch (mode) {
      case 'Short Break':
        title = 'Short break complete';
        body = 'Your short break is over. Ready to focus again?';
        break;

      case 'Long Break':
        title = 'Long break complete';
        body = 'Your long break is over. Ready to get back to it?';
        break;

      default:
        title = 'Focus session complete';
        body = 'Great work! Your focus session has finished.';
    }

    final details = _details(
      channelId: 'syncpace_focus',
      channelName: 'Focus Timer',
      channelDescription: 'Focus and break completion alerts',
      sound: _focusSound,
    );

    await _plugin.zonedSchedule(
      focusCompletionNotificationId,
      title,
      body,
      tz.TZDateTime.from(endTime, tz.local),
      details,
      androidScheduleMode: await _scheduleMode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelFocusCompletion() async {
    await init();
    await _plugin.cancel(focusCompletionNotificationId);
  }

  Future<void> cancelTaskReminder(String taskId) async {
    await init();

    await _plugin.cancel(_notificationId(taskId));
    await _plugin.cancel(_overdueNotificationId(taskId));

    for (var index = 0; index < _maxRemindersPerTask; index++) {
      await _plugin.cancel(_reminderNotificationId(taskId, index));
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
