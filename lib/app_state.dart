import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'db/db_service.dart';
import 'services/notification_service.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  Json? user;

  UserPreferences preferences = const UserPreferences();

  // This role comes from a Firebase-verified ID token,
  // never from the locally stored Couchbase profile.
  String _verifiedRole = 'client';

  String get role => _verifiedRole;

  bool get isAdmin => _verifiedRole == 'admin';

  // ----------------------------------------------------------
  // USER GETTERS
  // ----------------------------------------------------------

  String get uid => (user?['id'] as String?) ?? '';

  String get firebaseUid => (user?['firebaseUid'] as String?) ?? '';

  String get username => (user?['username'] as String?) ?? '';

  String get displayName => (user?['displayName'] as String?) ?? username;

  String get avatar => (user?['avatar'] as String?) ?? 'male';

  String get email =>
      (user?['email'] as String?) ??
      FirebaseAuth.instance.currentUser?.email ??
      '';

  bool get isLoggedIn => user != null;

  // ----------------------------------------------------------
  // USER PREFERENCE GETTERS
  // ----------------------------------------------------------

  bool get darkMode => preferences.appearanceMode == 'dark';

  String get appearanceMode => preferences.appearanceMode;

  String get colorTheme => preferences.colorTheme;

  int get studyGoalMinutes => preferences.studyGoalMinutes;

  int get dailyStudyLimitMinutes => preferences.dailyStudyLimitMinutes;

  int get restGoalMinutes => preferences.restGoalMinutes;

  String get examName => preferences.examName;

  String get examDate => preferences.examDate;

  int get focusDuration => preferences.focusDuration;

  int get breakDuration => preferences.breakDuration;

  int get longBreakDuration => preferences.longBreakDuration;

  // ----------------------------------------------------------
  // FIREBASE ROLE VERIFICATION
  // ----------------------------------------------------------

  Future<void> _refreshRoleFromFirebase() async {
    _verifiedRole = 'client';

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null || !firebaseUser.emailVerified) {
      return;
    }

    try {
      // Force a token refresh so changed custom claims can be detected.
      final tokenResult = await firebaseUser.getIdTokenResult(true);
      final claims = tokenResult.claims ?? const <String, dynamic>{};
      final claimRole = claims['role'];

      if (claimRole is String && claimRole.toLowerCase() == 'admin') {
        _verifiedRole = 'admin';
      }
    } catch (error) {
      // Fail closed: token verification problems never grant Admin.
      _verifiedRole = 'client';
      debugPrint('Firebase role verification failed: $error');
    }
  }

  // ----------------------------------------------------------
  // RESTORE SESSION
  // ----------------------------------------------------------

  Future<void> restore() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    // Recover confirmed account deletion before restoring any session.
    try {
      final recoveredDeletion =
          await DbService.instance.recoverPendingAccountDeletion(
        authenticatedFirebaseUid: firebaseUser?.uid,
      );

      if (recoveredDeletion) {
        user = null;
        _verifiedRole = 'client';
        preferences = const UserPreferences();

        await DbService.instance.clearSession();

        notifyListeners();
        return;
      }
    } catch (error) {
      debugPrint('Pending account deletion recovery failed: $error');

      // If Firebase has no authenticated user, allow the app to open
      // without restoring a session. The marker remains for another retry.
      if (firebaseUser == null) {
        user = null;
        _verifiedRole = 'client';
        preferences = const UserPreferences();

        await DbService.instance.clearSession();

        notifyListeners();
        return;
      }

      rethrow;
    }

    // A pending logout takes priority over normal session restoration.
    if (await DbService.instance.hasPendingLogout()) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (error) {
        // Keep the marker so another startup can retry sign-out.
        debugPrint('Pending Firebase sign-out failed: $error');
      }

      // Remove the marker only after Firebase confirms no user is active.
      if (FirebaseAuth.instance.currentUser == null) {
        await DbService.instance.clearLogoutMarker();
      }

      user = null;
      _verifiedRole = 'client';
      preferences = const UserPreferences();

      await DbService.instance.clearSession();

      notifyListeners();
      return;
    }

    if (firebaseUser == null) {
      user = null;
      _verifiedRole = 'client';
      preferences = const UserPreferences();

      await DbService.instance.clearSession();

      notifyListeners();
      return;
    }

    // Do not restore an unverified Firebase account as a logged-in user.
    if (!firebaseUser.emailVerified) {
      user = null;
      preferences = const UserPreferences();

      await DbService.instance.clearSession();

      notifyListeners();
      return;
    }

    await _refreshRoleFromFirebase();

    user = await DbService.instance.getOrCreateFirebaseUser(
      firebaseUid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
    );

    await DbService.instance.setSession(uid);

    // Admin accounts do not load Client preferences or task reminders.
    if (!isAdmin) {
      await _loadPreferences();

      // Rebuild upcoming task reminders for Client accounts only.
      await DbService.instance.refreshTaskNotifications(uid);
    } else {
      preferences = const UserPreferences();
    }

    notifyListeners();
  }

  Future<void> _recordAuditSafely({
    required String event,
    required String result,
    String? auditUid,
    String? auditFirebaseUid,
    Map<String, Object?> metadata = const {},
  }) async {
    try {
      await DbService.instance.recordAuditEvent(
        event: event,
        result: result,
        uid: auditUid,
        firebaseUid: auditFirebaseUid,
        metadata: metadata,
      );
    } catch (_) {
      // Audit failures must never interrupt account operations.
    }
  }
  // ----------------------------------------------------------
  // LOGIN
  // ----------------------------------------------------------

  Future<void> login(Json u) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null || !firebaseUser.emailVerified) {
      throw Exception('Please sign in with a verified account.');
    }

    if (u['type'] != 'user' ||
        u['firebaseUid'] != firebaseUser.uid ||
        u['id'] is! String ||
        (u['id'] as String).isEmpty) {
      throw Exception('The account identity could not be verified.');
    }

    // Only a verified, matching login can clear a pending logout.
    await DbService.instance.clearLogoutMarker();

    await _refreshRoleFromFirebase();

    user = u;

    await DbService.instance.setSession(uid);

    // Admin accounts do not load Client preferences or task reminders.
    if (!isAdmin) {
      await _loadPreferences();

      // Rebuild upcoming task reminders for Client accounts only.
      await DbService.instance.refreshTaskNotifications(uid);
    } else {
      preferences = const UserPreferences();
    }

    await _recordAuditSafely(
      event: 'login_success',
      result: 'success',
      auditUid: uid,
      auditFirebaseUid: firebaseUser.uid,
    );

    notifyListeners();
  }

  // ----------------------------------------------------------
  /// Completes the local app transition after Firebase account deletion.
  /// Firebase deletion already signs out the deleted account, so this
  /// intentionally does not create another pending logout or sign out again.
  Future<void> completeAccountDeletion() async {
    try {
      await DbService.instance.clearSession();
    } catch (error) {
      debugPrint('Unable to clear deleted account session: $error');
    } finally {
      // Always clear the in-memory account state,
      // even if local session cleanup fails.
      user = null;
      _verifiedRole = 'client';
      preferences = const UserPreferences();

      notifyListeners();
    }
  }
  // LOGOUT
  // ----------------------------------------------------------

  Future<void> logout() async {
    final auditUid = user?['id'] as String?;
    final auditFirebaseUid = FirebaseAuth.instance.currentUser?.uid;

    await _recordAuditSafely(
      event: 'logout_started',
      result: 'initiated',
      auditUid: auditUid,
      auditFirebaseUid: auditFirebaseUid,
    );

    // Do not attempt sign-out unless the logout intent is safely stored.
    await DbService.instance.beginLogout();

    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      try {
        await DbService.instance.clearSession();
      } finally {
        // Always clear the in-memory account state, even if
        // Firebase sign-out or local session cleanup fails.
        user = null;
        _verifiedRole = 'client';
        preferences = const UserPreferences();

        notifyListeners();
      }
    }
  }

  // ----------------------------------------------------------
  // UPDATE PROFILE
  // ----------------------------------------------------------

  Future<void> updateProfile({
    required String username,
    required String displayName,
    required String avatar,
  }) async {
    if (user == null) return;

    final cleanUsername = username.trim();
    final cleanDisplayName = displayName.trim();

    if (cleanUsername.length < 3) {
      throw Exception('Username must contain at least 3 characters.');
    }

    if (cleanDisplayName.isEmpty) {
      throw Exception('Display name cannot be empty.');
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null || !firebaseUser.emailVerified) {
      throw Exception(
          'Please sign in with a verified account to update your profile.');
    }

    await DbService.instance.updateProfile(
      uid: uid,
      firebaseUid: firebaseUser.uid,
      username: cleanUsername,
      displayName: cleanDisplayName,
      avatar: avatar,
    );

    await FirebaseAuth.instance.currentUser
        ?.updateDisplayName(cleanDisplayName);

    user = await DbService.instance.getUser(uid);

    await _recordAuditSafely(
      event: 'profile_updated',
      result: 'success',
      auditUid: uid,
      auditFirebaseUid: firebaseUser.uid,
      metadata: {
        'changedFields': ['username', 'displayName', 'avatar'],
      },
    );

    notifyListeners();
  }

  // ----------------------------------------------------------
  // LOAD USER PREFERENCES
  // ----------------------------------------------------------

  Future<void> _loadPreferences() async {
    if (user == null) {
      preferences = const UserPreferences();
      return;
    }

    preferences = await DbService.instance.loadPreferences(uid);
    _configureNotifications();
  }

  // ----------------------------------------------------------
  // UPDATE USER PREFERENCES
  // ----------------------------------------------------------

  Future<void> updatePreferences({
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
  }) async {
    if (user == null) return;

    final updated = preferences.copyWith(
      studyGoalMinutes: studyGoalMinutes,
      dailyStudyLimitMinutes: dailyStudyLimitMinutes,
      restGoalMinutes: restGoalMinutes,
      focusDuration: focusDuration,
      breakDuration: breakDuration,
      longBreakDuration: longBreakDuration,
      darkMode: darkMode,
      appearanceMode: appearanceMode,
      colorTheme: colorTheme,
      examName: examName,
      examDate: examDate,
      notificationsEnabled: notificationsEnabled,
      focusNotificationsEnabled: focusNotificationsEnabled,
      taskNotificationsEnabled: taskNotificationsEnabled,
      focusSound: focusSound,
      taskSound: taskSound,
      notificationVibration: notificationVibration,
      defaultNoteFontSize: defaultNoteFontSize,
      defaultNoteAlignment: defaultNoteAlignment,
    );

    if (updated.defaultNoteFontSize < 12 || updated.defaultNoteFontSize > 24) {
      throw Exception('Default note font size must be between 12 and 24.');
    }

    if (!const ['left', 'center', 'right', 'justify']
        .contains(updated.defaultNoteAlignment)) {
      throw Exception('Invalid default note paragraph alignment.');
    }

    if (updated.studyGoalMinutes < 30 || updated.studyGoalMinutes > 1440) {
      throw Exception('Study goal must be between 30 and 1440 minutes.');
    }

    if (updated.dailyStudyLimitMinutes < updated.studyGoalMinutes ||
        updated.dailyStudyLimitMinutes > 1440) {
      throw Exception(
        'Daily study limit must be at least your study goal '
        'and no more than 1440 minutes.',
      );
    }

    if (updated.restGoalMinutes < 60 || updated.restGoalMinutes > 1440) {
      throw Exception('Rest goal must be between 60 and 1440 minutes.');
    }

    if (updated.focusDuration < 1 || updated.focusDuration > 180) {
      throw Exception('Focus duration must be between 1 and 180 minutes.');
    }

    if (updated.breakDuration < 1 || updated.breakDuration > 60) {
      throw Exception('Break duration must be between 1 and 60 minutes.');
    }

    if (updated.longBreakDuration < 1 || updated.longBreakDuration > 90) {
      throw Exception('Long break must be between 1 and 90 minutes.');
    }

    await DbService.instance.savePreferences(
      uid: uid,
      preferences: updated,
    );

    preferences = updated;
    _configureNotifications();
    notifyListeners();
  }

  void _configureNotifications() {
    NotificationService.instance.configurePreferences(
      notificationsEnabled: preferences.notificationsEnabled,
      focusNotificationsEnabled: preferences.focusNotificationsEnabled,
      taskNotificationsEnabled: preferences.taskNotificationsEnabled,
      focusSound: preferences.focusSound,
      taskSound: preferences.taskSound,
      notificationVibration: preferences.notificationVibration,
    );
  }

  // ----------------------------------------------------------
  // DARK MODE
  // ----------------------------------------------------------

  Future<void> setDarkMode(bool enabled) {
    return updatePreferences(darkMode: enabled);
  }
}

final appState = AppState();
