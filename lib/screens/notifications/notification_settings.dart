import 'package:material_ui/material_ui.dart';

import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../services/notification_service.dart';
import '../../ui/sync_ui.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _busy = false;

  Color get _surface => context.syncCard;
  Color get _ink => context.syncInk;
  Color get _subtle => context.syncSubtle;

  Future<void> _save({
    bool? notificationsEnabled,
    bool? focusNotificationsEnabled,
    bool? taskNotificationsEnabled,
    String? focusSound,
    String? taskSound,
    bool? notificationVibration,
  }) async {
    await appState.updatePreferences(
      notificationsEnabled: notificationsEnabled,
      focusNotificationsEnabled: focusNotificationsEnabled,
      taskNotificationsEnabled: taskNotificationsEnabled,
      focusSound: focusSound,
      taskSound: taskSound,
      notificationVibration: notificationVibration,
    );
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _setMaster(bool enabled) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _save(notificationsEnabled: enabled);

      if (enabled) {
        final allowed = await NotificationService.instance.requestPermission();

        await DbService.instance.refreshTaskNotifications(appState.uid);

        _message(
          allowed
              ? 'Notifications are enabled on this device.'
              : 'SyncPace is enabled, but device permission is denied. Allow notifications in device settings.',
        );
      } else {
        await NotificationService.instance.cancelAll();
        _message('All SyncPace notifications are turned off.');
      }
    } catch (error) {
      _message('Unable to update notification settings: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setFocus(bool enabled) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _save(focusNotificationsEnabled: enabled);

      if (enabled && appState.preferences.notificationsEnabled) {
        await NotificationService.instance.requestPermission();
      } else {
        await NotificationService.instance.cancelFocusCompletion();
      }

      _message(
        enabled
            ? 'Focus Timer notifications enabled.'
            : 'Focus Timer notifications disabled.',
      );
    } catch (error) {
      _message('Unable to update Focus Timer notifications: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setTasks(bool enabled) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _save(taskNotificationsEnabled: enabled);

      if (enabled && appState.preferences.notificationsEnabled) {
        await NotificationService.instance.requestPermission();
      }

      await DbService.instance.refreshTaskNotifications(appState.uid);

      _message(
        enabled ? 'Task reminders enabled.' : 'Task reminders disabled.',
      );
    } catch (error) {
      _message('Unable to update task reminders: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setFocusSound(String? value) async {
    if (value == null || _busy) return;

    setState(() => _busy = true);

    try {
      await _save(focusSound: value);
      _message('Focus Timer sound preference updated.');
    } catch (error) {
      _message('Unable to update Focus Timer sound: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setTaskSound(String? value) async {
    if (value == null || _busy) return;

    setState(() => _busy = true);

    try {
      await _save(taskSound: value);
      await DbService.instance.refreshTaskNotifications(appState.uid);
      _message('Task Reminder sound preference updated.');
    } catch (error) {
      _message('Unable to update Task Reminder sound: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setVibration(bool enabled) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _save(notificationVibration: enabled);
      await DbService.instance.refreshTaskNotifications(appState.uid);
      _message('Vibration preference updated.');
    } catch (error) {
      _message('Unable to update vibration: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestPermission() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final allowed = await NotificationService.instance.requestPermission();

      _message(
        allowed
            ? 'Notification permission is granted.'
            : 'Notification permission is not granted. Enable it in your device settings.',
      );
    } catch (error) {
      _message('Unable to request notification permission: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendTest() async {
    if (_busy) return;

    final preferences = appState.preferences;

    if (!preferences.notificationsEnabled) {
      _message('Turn on notifications before sending a test.');
      return;
    }

    setState(() => _busy = true);

    try {
      final sent = await NotificationService.instance.testNotification(
        sound: preferences.taskSound,
        vibration: preferences.notificationVibration,
      );

      _message(
        sent
            ? 'Test notification submitted. Check your notification panel.'
            : 'Test notification could not be displayed. Check your device permission.',
      );
    } catch (error) {
      _message('Unable to send test notification: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: TextStyle(
          color: context.syncAccent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _settingsCard(List<Widget> children) {
    return Card(
      color: _surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: context.syncLine),
      ),
      child: Column(children: children),
    );
  }

  Widget _switchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    IconData? icon,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: _busy ? null : onChanged,
      secondary: icon == null ? null : Icon(icon, color: context.syncAccent),
      title: Text(
        title,
        style: TextStyle(
          color: _ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: _subtle, fontSize: 12),
      ),
      activeTrackColor: context.syncAccent,
    );
  }

  Widget _soundSelector({
    required String title,
    required String value,
    required ValueChanged<String?>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: context.syncTint,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.syncLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.syncLine),
              ),
            ),
            dropdownColor: _surface,
            style: TextStyle(color: _ink),
            items: const [
              DropdownMenuItem(
                value: 'default',
                child: Text('System Default'),
              ),
              DropdownMenuItem(
                value: 'silent',
                child: Text('Silent'),
              ),
            ],
            onChanged: _busy ? null : onChanged,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final preferences = appState.preferences;
        final masterEnabled = preferences.notificationsEnabled;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notification Settings'),
            centerTitle: true,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.syncTint,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.syncLine),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_rounded,
                      size: 34,
                      color: context.syncAccent,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Stay on track',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Choose which reminders SyncPace can send you.',
                            style: TextStyle(
                              color: _subtle,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _sectionTitle('GENERAL'),
              _settingsCard([
                _switchTile(
                  title: 'Allow Notifications',
                  subtitle: 'Master control for all SyncPace alerts.',
                  value: masterEnabled,
                  icon: Icons.notifications_outlined,
                  onChanged: _setMaster,
                ),
              ]),
              _sectionTitle('NOTIFICATION TYPES'),
              _settingsCard([
                _switchTile(
                  title: 'Focus Timer',
                  subtitle: 'Get notified when a focus session ends.',
                  value: preferences.focusNotificationsEnabled,
                  icon: Icons.timer_outlined,
                  onChanged: masterEnabled ? _setFocus : null,
                ),
                Divider(height: 1, color: context.syncLine),
                _switchTile(
                  title: 'Task Reminders',
                  subtitle: 'Receive alerts for scheduled tasks.',
                  value: preferences.taskNotificationsEnabled,
                  icon: Icons.event_note_outlined,
                  onChanged: masterEnabled ? _setTasks : null,
                ),
              ]),
              _sectionTitle('SOUND & VIBRATION'),
              _settingsCard([
                _soundSelector(
                  title: 'Focus Timer Sound',
                  value: preferences.focusSound,
                  onChanged: masterEnabled ? _setFocusSound : null,
                ),
                Divider(height: 1, color: context.syncLine),
                _soundSelector(
                  title: 'Task Reminder Sound',
                  value: preferences.taskSound,
                  onChanged: masterEnabled ? _setTaskSound : null,
                ),
                Divider(height: 1, color: context.syncLine),
                _switchTile(
                  title: 'Vibration',
                  subtitle: 'Vibrate when a notification arrives.',
                  value: preferences.notificationVibration,
                  icon: Icons.vibration_outlined,
                  onChanged: masterEnabled ? _setVibration : null,
                ),
              ]),
              _sectionTitle('TEST & PERMISSIONS'),
              _settingsCard([
                ListTile(
                  leading: Icon(
                    Icons.verified_user_outlined,
                    color: context.syncAccent,
                  ),
                  title: Text(
                    'Device Permission',
                    style: TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Allow SyncPace notifications in your device settings.',
                    style: TextStyle(color: _subtle, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: _busy ? null : _requestPermission,
                    child: const Text('Request'),
                  ),
                ),
                Divider(height: 1, color: context.syncLine),
                ListTile(
                  leading: Icon(
                    Icons.send_rounded,
                    color: context.syncAccent,
                  ),
                  title: Text(
                    'Send Test Notification',
                    style: TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Check how your notification settings work.',
                    style: TextStyle(color: _subtle, fontSize: 12),
                  ),
                  trailing: IconButton(
                    tooltip: 'Send test notification',
                    onPressed: _busy ? null : _sendTest,
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    color: context.syncAccent,
                  ),
                ),
              ]),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        );
      },
    );
  }
}
