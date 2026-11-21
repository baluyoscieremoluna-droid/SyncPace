import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'db/db_service.dart';
import 'models.dart';

// SyncPace mint-green accent.
const defaultPrimary = Color(0xFF65B99A);

class AppState extends ChangeNotifier {
  Json? user;

  Color primary = defaultPrimary;

  UserPreferences preferences = const UserPreferences();

  String get uid => user!['id'] as String;

  String get firebaseUid => (user?['firebaseUid'] as String?) ?? '';

  String get username => (user?['username'] as String?) ?? '';

  String get displayName => (user?['displayName'] as String?) ?? username;

  String get avatar => (user?['avatar'] as String?) ?? 'male';

  bool get isLoggedIn => user != null;

  // ----------------------------------------------------------
  // THEME AND USER PREFERENCE GETTERS
  // ----------------------------------------------------------

  bool get darkMode => preferences.darkMode;

  int get studyGoalMinutes => preferences.studyGoalMinutes;

  int get dailyStudyLimitMinutes => preferences.dailyStudyLimitMinutes;

  int get restGoalMinutes => preferences.restGoalMinutes;

  int get focusDuration => preferences.focusDuration;

  int get breakDuration => preferences.breakDuration;

  int get longBreakDuration => preferences.longBreakDuration;

  // ----------------------------------------------------------
  // RESTORE SESSION
  // ----------------------------------------------------------

  Future<void> restore() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      user = null;
      preferences = const UserPreferences();

      await DbService.instance.clearSession();
      await _loadColor();

      notifyListeners();
      return;
    }

    user = await DbService.instance.getOrCreateFirebaseUser(
      firebaseUid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
    );

    await DbService.instance.setSession(uid);

    await _loadColor();
    await _loadPreferences();

    notifyListeners();
  }

  // ----------------------------------------------------------
  // LOGIN
  // ----------------------------------------------------------

  Future<void> login(Json u) async {
    user = u;

    await DbService.instance.setSession(uid);

    await _loadColor();
    await _loadPreferences();

    notifyListeners();
  }

  // ----------------------------------------------------------
  // LOGOUT
  // ----------------------------------------------------------

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    await DbService.instance.clearSession();

    user = null;
    primary = defaultPrimary;
    preferences = const UserPreferences();

    notifyListeners();
  }

  // ----------------------------------------------------------
  // UPDATE PROFILE
  // ----------------------------------------------------------

  Future<void> updateProfile({
    required String displayName,
    required String avatar,
  }) async {
    if (user == null) return;

    await DbService.instance.updateProfile(
      uid: uid,
      displayName: displayName,
      avatar: avatar,
    );

    user = await DbService.instance.getUser(uid);

    notifyListeners();
  }

  // ----------------------------------------------------------
  // THEME COLOR
  // ----------------------------------------------------------

  Future<void> setPrimary(Color color) async {
    if (user == null) return;

    primary = color;

    await DbService.instance.saveColor(
      uid,
      color.toARGB32(),
    );

    notifyListeners();
  }

  Future<void> _loadColor() async {
    if (user == null) {
      primary = defaultPrimary;
      return;
    }

    final color = await DbService.instance.loadColor(uid);

    primary = color == null ? defaultPrimary : Color(color);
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
    );

    // Daily study goal: 30 minutes to 24 hours.
    if (updated.studyGoalMinutes < 30 || updated.studyGoalMinutes > 1440) {
      throw Exception(
        'Study goal must be between 30 and 1440 minutes.',
      );
    }

    // Daily study limit: at least the study goal,
    // with a maximum of 24 hours.
    if (updated.dailyStudyLimitMinutes < updated.studyGoalMinutes ||
        updated.dailyStudyLimitMinutes > 1440) {
      throw Exception(
        'Daily study limit must be at least your study goal and no more than 1440 minutes.',
      );
    }

    // Daily rest goal: 1 to 24 hours.
    if (updated.restGoalMinutes < 60 || updated.restGoalMinutes > 1440) {
      throw Exception(
        'Rest goal must be between 60 and 1440 minutes.',
      );
    }

    // Focus duration: 1 to 180 minutes.
    if (updated.focusDuration < 1 || updated.focusDuration > 180) {
      throw Exception(
        'Focus duration must be between 1 and 180 minutes.',
      );
    }

    // Short break: 1 to 60 minutes.
    if (updated.breakDuration < 1 || updated.breakDuration > 60) {
      throw Exception(
        'Break duration must be between 1 and 60 minutes.',
      );
    }

    // Long break: 1 to 90 minutes.
    if (updated.longBreakDuration < 1 || updated.longBreakDuration > 90) {
      throw Exception(
        'Long break must be between 1 and 90 minutes.',
      );
    }

    preferences = updated;

    await DbService.instance.savePreferences(
      uid: uid,
      preferences: preferences,
    );

    notifyListeners();
  }

  // ----------------------------------------------------------
  // DARK MODE
  // ----------------------------------------------------------

  Future<void> setDarkMode(bool enabled) {
    return updatePreferences(darkMode: enabled);
  }
}

final appState = AppState();
