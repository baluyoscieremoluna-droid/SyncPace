import 'package:material_ui/material_ui.dart';

import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../models.dart';
import '../../ui/sync_ui.dart';


class NotificationInboxScreen extends StatefulWidget {
  const NotificationInboxScreen({super.key});

  @override
  State<NotificationInboxScreen> createState() =>
      _NotificationInboxScreenState();
}

class _NotificationInboxScreenState extends State<NotificationInboxScreen> {
  late final Stream<List<NotificationRecord>> _notifications =
      DbService.instance.watchNotifications(appState.uid);

  Future<void> _markAsRead(NotificationRecord notification) async {
    await DbService.instance.markNotificationRead(
      uid: appState.uid,
      notificationId: notification.id,
    );
  }

  Future<void> _deleteNotification(
    NotificationRecord notification,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.syncCard,
        title: Text(
          'Delete notification?',
          style: TextStyle(color: context.syncInk),
        ),
        content: Text(
          'This notification will be permanently removed.',
          style: TextStyle(color: context.syncSubtle),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.syncSubtle),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    await DbService.instance.deleteNotification(
      uid: appState.uid,
      notificationId: notification.id,
    );
  }

  String _formatDate(int timestamp) {
    if (timestamp <= 0) return '';

    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final time =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    if (day == today) return 'Today · $time';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday · $time';
    }

    return '${date.day}/${date.month}/${date.year} · $time';
  }

  IconData _iconFor(String category) {
    switch (category) {
      case 'focus':
        return Icons.timer_rounded;
      case 'push':
        return Icons.campaign_outlined;
      case 'task':
        return Icons.task_alt_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: context.syncInk,
        elevation: 0,
      ),
      body: StreamBuilder<List<NotificationRecord>>(
        stream: _notifications,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load notifications.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.syncSubtle),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: context.syncAccent),
            );
          }

          final notifications = (snapshot.data ?? <NotificationRecord>[])
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          if (notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 48,
                      color: context.syncSubtle,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'You’re all caught up',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: context.syncInk,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your notification history will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.syncSubtle),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = notifications[index];

              return Dismissible(
                key: ValueKey(notification.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  final shouldDelete = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      backgroundColor: context.syncCard,
                      title: Text(
                        'Delete notification?',
                        style: TextStyle(color: context.syncInk),
                      ),
                      content: Text(
                        'This notification will be permanently removed.',
                        style: TextStyle(color: context.syncSubtle),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          child: Text(
                            'Cancel',
                            style: TextStyle(color: context.syncSubtle),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, true),
                          child: const Text(
                            'Delete',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );

                  return shouldDelete == true;
                },
                onDismissed: (_) async {
                  await DbService.instance.deleteNotification(
                    uid: appState.uid,
                    notificationId: notification.id,
                  );
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 22),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                child: Material(
                color: context.syncCard,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: notification.isRead
                      ? null
                      : () => _markAsRead(notification),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: context.syncCard2,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _iconFor(notification.category),
                            color: context.syncAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      notification.title,
                                      style: TextStyle(
                                        color: context.syncInk,
                                        fontWeight: notification.isRead
                                            ? FontWeight.w600
                                            : FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!notification.isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: context.syncAccent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              if (notification.body.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  notification.body,
                                  style: TextStyle(
                                    color: context.syncSubtle,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                _formatDate(notification.createdAt),
                                style: TextStyle(
                                  color: context.syncSubtle,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
