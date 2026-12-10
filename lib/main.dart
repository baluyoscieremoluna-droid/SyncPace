import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_state.dart';
import 'db/db_service.dart';
import 'screens/welcome/welcome_layout_preview.dart';
import 'screens/dashboard/shell.dart';
import 'screens/admin/admin_shell.dart';
import 'services/notification_service.dart';
import 'firebase_options.dart';
import 'theme/sync_theme.dart';

// ==========================================================
// FIREBASE BACKGROUND MESSAGE HANDLER
// ==========================================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

// ==========================================================
// MAIN
// ==========================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register Firebase background message handler.
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  // Initialize Couchbase Lite Enterprise.
  await DbService.init();

  // Initialize local notifications without prompting for permission.
  // Permission will be requested from Notification Settings.
  await NotificationService.instance.init();

  // Restore the saved user session and preferences.
  await appState.restore();

  // Record foreground Firebase messages in the persistent inbox.
  // NotificationService remains responsible for displaying the push.
  FirebaseMessaging.onMessage.listen((message) async {
    if (!appState.isLoggedIn) return;

    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'New notification';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';

    try {
      await DbService.instance.saveNotification(
        uid: appState.uid,
        id: message.messageId == null
            ? null
            : "push::${appState.uid}_${message.messageId}",
        title: title,
        body: body,
        category: 'push',
      );
    } catch (error) {
      debugPrint('Unable to save push notification history: $error');
    }
  });

  // Launch SyncPace.
  runApp(const SyncPaceApp());
}

// ==========================================================
// SYNCPACE APPLICATION
// ==========================================================

class SyncPaceApp extends StatelessWidget {
  const SyncPaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SyncPace',
      debugShowCheckedModeBanner: false,
      theme: SyncTheme.light(themeId: appState.colorTheme),
      darkTheme: SyncTheme.dark(themeId: appState.colorTheme),
      themeMode: ThemeMode.light,
      home: const _AppHomeRouter(),
      builder: (context, child) {
        return ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final brightness = MediaQuery.platformBrightnessOf(context);

            final isDark = switch (appState.appearanceMode) {
              'dark' => true,
              'system' => brightness == Brightness.dark,
              _ => false,
            };

            return Theme(
              data: isDark
                  ? SyncTheme.dark(themeId: appState.colorTheme)
                  : SyncTheme.light(themeId: appState.colorTheme),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}

class _AppHomeRouter extends StatelessWidget {
  const _AppHomeRouter();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (!appState.isLoggedIn) {
          return const KeyedSubtree(
            key: ValueKey('signed-out-root'),
            child: WelcomeLayoutPreview(),
          );
        }

        if (appState.isAdmin) {
          return const KeyedSubtree(
            key: ValueKey('admin-root'),
            child: AdminShell(),
          );
        }

        return const KeyedSubtree(
          key: ValueKey('client-root'),
          child: HomeShell(),
        );
      },
    );
  }
}
