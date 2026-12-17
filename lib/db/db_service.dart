import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cbl/cbl.dart';
import 'package:cbl_flutter/cbl_flutter.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models.dart';
import '../services/notification_service.dart';
import '../services/firestore_security_alert_service.dart';

class SecurityIncidentSyncException implements Exception {
  SecurityIncidentSyncException(this.localIncidentId);

  final String localIncidentId;

  @override
  String toString() =>
      'The report was saved locally but could not be sent to the administrator.';
}

class DbService {
  DbService._();

  static final DbService instance = DbService._();

  static const String _databaseName = 'syncpace';

  static const String _accountDeletionMarkerId =
      'account_deletion_pending::current';

  static const String _logoutMarkerId = 'logout_pending::current';

  late AsyncDatabase _db;
  late AsyncCollection _col;

  bool _initialized = false;
  bool _couchbaseLiteInitialized = false;
  Future<void>? _initializing;

  static Future<void> init() async {
    await instance._ensureInitialized();
  }

  Future<void> _initialize() async {
    if (_initialized) return;

    if (!_couchbaseLiteInitialized) {
      await CouchbaseLiteFlutter.init();
      _couchbaseLiteInitialized = true;
    }

    _db = await Database.openAsync(_databaseName);
    print('[SyncPace] Couchbase database path: ${_db.path}');
    _col = await _db.defaultCollection;

    // Index on the two fields every screen filters by, so queries do not
    // have to scan every document in the database.
    try {
      await _col.createIndex(
        'typeUidIndex',
        ValueIndexConfiguration(['type', 'uid']),
      );
    } catch (_) {
      // An index is only an optimisation; never block app start-up on it.
    }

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

  /// Returns the active Couchbase database directory.
  Future<String?> backupDatabasePath() async {
    await _ensureInitialized();
    return _db.path;
  }

  /// Closes Couchbase Lite before a cold filesystem backup.
  Future<void> closeForBackup() async {
    await _ensureInitialized();

    await _db.close();

    _initialized = false;
    _initializing = null;
  }

  /// Reopens the existing database after backup or restore.
  Future<void> reopenAfterBackup() async {
    if (_initialized) return;

    _initializing = null;
    await _ensureInitialized();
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

  Map<String, Object?> _sanitizeAuditMetadata(
    Map<String, Object?> metadata,
  ) {
    final safe = <String, Object?>{};

    for (final entry in metadata.entries) {
      final value = entry.value;

      switch (entry.key) {
        case 'category':
          if (value is String && securityIncidentCategories.contains(value)) {
            safe['category'] = value;
          }
          break;

        case 'incidentId':
          if (value is String &&
              value.startsWith('security_incident::') &&
              value.length <= 256 &&
              !value.contains(RegExp(r'[\x00-\x1F\x7F]'))) {
            safe['incidentId'] = value;
          }
          break;

        case 'status':
          if (value is String &&
              {'open', 'investigating', 'closed'}.contains(value)) {
            safe['status'] = value;
          }
          break;

        case 'backupName':
          if (value is String &&
              RegExp(r'^[A-Za-z0-9_-]{1,80}\.cblite2$').hasMatch(value)) {
            safe['backupName'] = value;
          }
          break;

        case 'backupSizeBytes':
          if (value is int && value >= 0 && value <= 1099511627776) {
            safe['backupSizeBytes'] = value;
          }
          break;

        case 'backupTimestamp':
          if (value is int && value > 0) {
            safe['backupTimestamp'] = value;
          }
          break;

        case 'changedFields':
          if (value is List) {
            final allowed = value
                .whereType<String>()
                .where(
                  (field) => {
                    'username',
                    'displayName',
                    'avatar',
                  }.contains(field),
                )
                .toSet()
                .toList();

            if (allowed.isNotEmpty) {
              safe['changedFields'] = allowed;
            }
          }
          break;
      }
    }

    return safe;
  }

  /// Records a security-relevant event without storing passwords,
  /// tokens, reset links, or private user content.
  Future<void> recordAuditEvent({
    required String event,
    required String result,
    String? uid,
    String? firebaseUid,
    Map<String, Object?> metadata = const {},
  }) async {
    await _ensureInitialized();

    final cleanEvent = event.trim();
    final cleanResult = result.trim();

    const allowedEvents = {
      'login_success',
      'logout_started',
      'profile_updated',
      'verification_email_resent',
      'security_incident_reported',
      'security_incident_status_changed',
      'database_backup_created',
      'database_backup_failed',
      'database_restore_started',
      'database_restore_succeeded',
      'database_restore_failed',
    };

    const allowedResults = {
      'success',
      'initiated',
      'failed',
    };

    if (!allowedEvents.contains(cleanEvent) ||
        cleanEvent.length > 64 ||
        cleanEvent.contains(RegExp(r'[\x00-\x1F\x7F]'))) {
      throw ArgumentError('Invalid audit event.');
    }

    if (!allowedResults.contains(cleanResult)) {
      throw ArgumentError('Invalid audit result.');
    }

    final authUser = FirebaseAuth.instance.currentUser;
    final cleanUid = uid?.trim();
    final cleanFirebaseUid = firebaseUid?.trim();

    if (cleanUid != null && cleanUid.isNotEmpty) {
      await _requireCurrentAccountOwner(cleanUid);
    }

    if (cleanFirebaseUid != null && cleanFirebaseUid.isNotEmpty) {
      if (authUser == null || authUser.uid != cleanFirebaseUid) {
        throw StateError('Audit actor identity verification failed.');
      }
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomPart = math.Random.secure().nextInt(1 << 32);
    final actorKey =
        (uid == null || uid.trim().isEmpty) ? 'anonymous' : uid.trim();

    final id = 'audit::$actorKey::$timestamp::$randomPart';

    final record = <String, Object?>{
      'type': 'audit_log',
      'event': cleanEvent,
      'result': cleanResult,
      'timestamp': timestamp,
      'metadata': _sanitizeAuditMetadata(metadata),
    };

    if (uid != null && uid.trim().isNotEmpty) {
      record['uid'] = uid.trim();
      record['actorUid'] = uid.trim();
    }

    if (firebaseUid != null && firebaseUid.trim().isNotEmpty) {
      record['actorFirebaseUid'] = firebaseUid.trim();
    }

    await _put(id, record);
  }

  /// Returns only audit records belonging to the requested account.
  /// This method does not provide cross-account Admin access.
  Future<List<Json>> auditLogsOnce({
    required String uid,
    int limit = 100,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final cleanUid = uid.trim();

    if (cleanUid.isEmpty) {
      throw ArgumentError('A valid account UID is required.');
    }

    final safeLimit = limit < 1 ? 1 : (limit > 500 ? 500 : limit);

    final records = await _queryDocuments('audit_log', uid: cleanUid);

    records.sort((a, b) {
      final aTime = a['timestamp'] as int? ?? 0;
      final bTime = b['timestamp'] as int? ?? 0;
      return bTime.compareTo(aTime);
    });

    return records.take(safeLimit).toList();
  }

  /// Turns one `SELECT *` row into a plain map (or null if it is empty).
  Json? _unwrapRow(Result row) {
    final data = row.toPlainMap();

    if (data.isEmpty) return null;

    final value = data.values.first;

    if (value is! Map) return null;

    return Map<String, Object?>.from(value);
  }

  /// One-time query. Pass [uid] to let the database filter by user instead
  /// of loading every document of that type.
  Future<List<Json>> _queryDocuments(String type, {String? uid}) async {
    await _ensureInitialized();

    final query = await _db.createQuery(
      uid == null
          ? r'SELECT * FROM _ WHERE type = $type'
          : r'SELECT * FROM _ WHERE type = $type AND uid = $uid',
    );

    final parameters = Parameters()..setValue(type, name: 'type');
    if (uid != null) parameters.setValue(uid, name: 'uid');

    await query.setParameters(parameters);

    final resultSet = await query.execute();
    final rows = await resultSet.allResults();

    return rows.map(_unwrapRow).whereType<Json>().toList();
  }

  /// LIVE query: Couchbase Lite pushes a new list only when a matching
  /// document is added, changed or deleted. No polling.
  Stream<List<T>> _watch<T>(
    String type,
    String uid,
    T Function(Json) convert,
  ) {
    Stream<List<T>> watchQuery() async* {
      await _ensureInitialized();
      await _requireCurrentAccountOwner(uid);

      final query = await _db.createQuery(
        r'SELECT * FROM _ WHERE type = $type AND uid = $uid',
      );

      final parameters = Parameters()
        ..setValue(type, name: 'type')
        ..setValue(uid, name: 'uid');

      await query.setParameters(parameters);

      yield* query.changes().asyncMap((change) async {
        await _requireCurrentAccountOwner(uid);
        final rows = await change.results.allResults();

        return rows.map(_unwrapRow).whereType<Json>().map(convert).toList();
      });
    }

    return watchQuery().asBroadcastStream();
  }

  // ----------------------------------------------------------
  // DISABLED LEGACY LOCAL AUTHENTICATION
  // Firebase Authentication is the only supported login system.
  // Existing legacy user documents are intentionally preserved.
  // ----------------------------------------------------------

  @Deprecated('Use Firebase Authentication instead.')
  Future<Json> signUp(
    String username,
    String password,
    String avatar,
  ) async {
    throw UnsupportedError(
      'Local registration is disabled. Use Firebase Authentication.',
    );
  }

  @Deprecated('Use Firebase Authentication instead.')
  Future<Json> logIn(
    String username,
    String password,
  ) async {
    throw UnsupportedError(
      'Local login is disabled. Use Firebase Authentication.',
    );
  }

  // ----------------------------------------------------------
  // LOCAL USERNAME LOOKUP
  // ----------------------------------------------------------

  Future<String?> findFirebaseEmailByUsername(String username) async {
    await _ensureInitialized();

    final cleanUsername = username.trim().toLowerCase();

    if (cleanUsername.isEmpty) return null;

    final users = await _queryDocuments('user');

    final matches = users.where((user) {
      final storedUsername =
          (user['username'] as String? ?? '').trim().toLowerCase();

      final firebaseUid = user['firebaseUid'] as String?;
      final email = user['email'] as String?;

      return storedUsername == cleanUsername &&
          firebaseUid != null &&
          firebaseUid.isNotEmpty &&
          email != null &&
          email.isNotEmpty;
    }).toList();

    // Do not authenticate if the local username is ambiguous.
    if (matches.length != 1) return null;

    return (matches.first['email'] as String).trim().toLowerCase();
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
    // Determine the local role exclusively from Firebase Custom Claims.
    final authUser = FirebaseAuth.instance.currentUser;

    if (authUser == null || authUser.uid != firebaseUid) {
      throw StateError('Authenticated Firebase account mismatch.');
    }

    final tokenResult = await authUser.getIdTokenResult(true);
    final claims = tokenResult.claims ?? const <String, dynamic>{};
    final accountRole = claims['role']?.toString().toLowerCase() == 'admin'
        ? 'admin'
        : 'client';

    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username?.trim() ?? '';
    final id = 'user::firebase_$firebaseUid';

    Future<Json> updateExistingRecord(
      Json existing,
      String recordId,
    ) async {
      if (existing['type'] != 'user' ||
          existing['firebaseUid'] != firebaseUid) {
        throw Exception('Firebase profile identity verification failed.');
      }

      final updated = Map<String, Object?>.from(existing);

      if (cleanEmail.isNotEmpty) {
        updated['email'] = cleanEmail;
      }

      if (cleanUsername.isNotEmpty) {
        updated['username'] = cleanUsername;

        final currentDisplayName = updated['displayName'] as String?;

        if (currentDisplayName == null ||
            currentDisplayName.isEmpty ||
            currentDisplayName == existing['username']) {
          updated['displayName'] = cleanUsername;
        }
      }

      if (updated['avatar'] == null) {
        updated['avatar'] = avatar;
      }

      updated['firebaseUid'] = firebaseUid;
      updated['type'] = 'user';
      updated['role'] = accountRole;
      updated['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

      await _put(recordId, updated);

      return {
        ...updated,
        'id': recordId,
      };
    }

    // Check the expected Firebase document first.
    final existing = await _get(id);

    if (existing != null) {
      if (existing['type'] != 'user' ||
          existing['firebaseUid'] != firebaseUid) {
        throw Exception(
          'A conflicting Couchbase user record was found.',
        );
      }

      return updateExistingRecord(existing, id);
    }

    // Check for an older record associated with this Firebase account.
    final users = await _queryDocuments('user');

    for (final existingUser in users) {
      if (existingUser['firebaseUid'] == firebaseUid) {
        final existingId = existingUser['id'] as String?;

        if (existingId != null && existingId.isNotEmpty) {
          return updateExistingRecord(existingUser, existingId);
        }
      }
    }

    // Create a new local profile if no record exists.
    final finalUsername =
        cleanUsername.isNotEmpty ? cleanUsername : cleanEmail.split('@').first;

    final user = <String, Object?>{
      'type': 'user',
      'role': accountRole,
      'firebaseUid': firebaseUid,
      'email': cleanEmail,
      'username': finalUsername,
      'displayName': finalUsername,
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

  /// Persists a logout intent before attempting Firebase sign-out.
  Future<void> beginLogout() async {
    await _put(_logoutMarkerId, {
      'type': 'logout_pending',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Checks whether a previous logout still needs to be completed.
  Future<bool> hasPendingLogout() async {
    final marker = await _get(_logoutMarkerId);

    if (marker == null) return false;

    if (marker['type'] != 'logout_pending') {
      throw Exception('The logout marker is invalid.');
    }

    return true;
  }

  /// Removes the logout marker after a verified login or completed sign-out.
  Future<void> clearLogoutMarker() async {
    await _delete(_logoutMarkerId);
  }

  /// Records that account deletion has started.
  /// The marker is tied to both the local and Firebase account IDs.
  Future<void> beginAccountDeletion({
    required String uid,
    required String firebaseUid,
  }) async {
    await _ensureInitialized();

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null ||
        !firebaseUser.emailVerified ||
        firebaseUser.uid != firebaseUid) {
      throw Exception(
        'The verified Firebase account does not match this deletion request.',
      );
    }

    final profile = await _get(uid);

    if (profile == null ||
        profile['type'] != 'user' ||
        profile['firebaseUid'] != firebaseUid) {
      throw Exception('Account identity verification failed.');
    }

    final existing = await _get(_accountDeletionMarkerId);

    if (existing != null) {
      if (existing['type'] != 'account_deletion_pending' ||
          existing['uid'] != uid ||
          existing['firebaseUid'] != firebaseUid) {
        throw Exception(
          'Another account deletion is pending on this device. '
          'Please resolve it before continuing.',
        );
      }

      return;
    }

    await _put(_accountDeletionMarkerId, {
      'type': 'account_deletion_pending',
      'uid': uid,
      'firebaseUid': firebaseUid,
      'firebaseDeletionConfirmed': false,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Called only after Firebase confirms that the account was deleted.
  Future<void> confirmAccountDeletion({
    required String uid,
    required String firebaseUid,
  }) async {
    await _ensureInitialized();

    final currentFirebaseUser = FirebaseAuth.instance.currentUser;

    if (currentFirebaseUser != null) {
      throw Exception(
        'A Firebase account is still authenticated. '
        'Sign out before confirming account deletion.',
      );
    }

    final profile = await _get(uid);

    if (profile == null ||
        profile['type'] != 'user' ||
        profile['firebaseUid'] != firebaseUid) {
      throw Exception(
        'Account identity verification failed. '
        'Deletion cannot be confirmed.',
      );
    }

    final marker = await _get(_accountDeletionMarkerId);

    if (marker == null ||
        marker['type'] != 'account_deletion_pending' ||
        marker['uid'] != uid ||
        marker['firebaseUid'] != firebaseUid ||
        marker['firebaseDeletionConfirmed'] != false) {
      throw Exception('Account deletion recovery marker is invalid.');
    }

    final updated = Map<String, Object?>.from(marker);
    updated['firebaseDeletionConfirmed'] = true;
    updated['confirmedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(_accountDeletionMarkerId, updated);
  }

  /// Resumes cleanup only when Firebase deletion was confirmed.
  ///
  /// An unconfirmed marker is discarded only when the same Firebase
  /// account is still authenticated, indicating deletion did not finish.
  Future<bool> recoverPendingAccountDeletion({
    required String? authenticatedFirebaseUid,
  }) async {
    await _ensureInitialized();

    final marker = await _get(_accountDeletionMarkerId);

    if (marker == null) return false;

    if (marker['type'] != 'account_deletion_pending' ||
        marker['uid'] is! String ||
        marker['firebaseUid'] is! String) {
      throw Exception('The pending account deletion marker is invalid.');
    }

    final uid = marker['uid'] as String;
    final firebaseUid = marker['firebaseUid'] as String;
    final confirmed = marker['firebaseDeletionConfirmed'] == true;

    if (!confirmed) {
      if (authenticatedFirebaseUid == firebaseUid) {
        // Firebase account still exists. Do not delete local records.
        await _delete(_accountDeletionMarkerId);
      }

      // If authentication is absent or belongs to another account,
      // the outcome is ambiguous. Preserve the local records.
      return false;
    }

    await deleteAccountData(
      uid: uid,
      firebaseUid: firebaseUid,
    );

    return true;
  }

  /// Deletes only the records belonging to the specified account.
  /// [uid] is the Couchbase user document ID.
  /// [firebaseUid] identifies the matching Firebase profile document.
  Future<void> deleteAccountData({
    required String uid,
    required String firebaseUid,
  }) async {
    await _ensureInitialized();

    final profile = await _get(uid);
    final marker = await _get(_accountDeletionMarkerId);

    final confirmedPendingDeletion = marker != null &&
        marker['type'] == 'account_deletion_pending' &&
        marker['uid'] == uid &&
        marker['firebaseUid'] == firebaseUid &&
        marker['firebaseDeletionConfirmed'] == true;

    final currentFirebaseUser = FirebaseAuth.instance.currentUser;

    if (!confirmedPendingDeletion ||
        (currentFirebaseUser != null &&
            currentFirebaseUser.uid == firebaseUid)) {
      throw Exception(
        'A confirmed Firebase account deletion is required. '
        'No data was deleted.',
      );
    }

    if (profile != null &&
        (profile['type'] != 'user' || profile['firebaseUid'] != firebaseUid)) {
      throw Exception(
        'Account identity verification failed. No data was deleted.',
      );
    }

    if (profile == null && !confirmedPendingDeletion) {
      throw Exception(
        'Account identity verification failed. No data was deleted.',
      );
    }

    // Cancel reminders before removing task documents.
    final tasks = await _queryDocuments('task', uid: uid);

    for (final task in tasks) {
      final taskId = task['id'] as String?;

      if (taskId != null &&
          taskId.isNotEmpty &&
          task['type'] == 'task' &&
          task['uid'] == uid) {
        await NotificationService.instance.cancelTaskReminder(taskId);
        await _delete(taskId);
      }
    }

    // Remove all other records owned by this Couchbase user.
    const userRecordTypes = [
      'note',
      'checkin',
      'focuslog',
      'notification',
      'settings',
    ];

    for (final type in userRecordTypes) {
      final records = await _queryDocuments(type, uid: uid);

      for (final record in records) {
        final recordId = record['id'] as String?;

        if (recordId != null &&
            recordId.isNotEmpty &&
            record['type'] == type &&
            record['uid'] == uid) {
          await _delete(recordId);
        }
      }
    }

    // User profile documents are matched by Firebase UID.
    final users = await _queryDocuments('user');

    for (final profile in users) {
      final profileId = profile['id'] as String?;

      if (profile['type'] == 'user' &&
          profile['firebaseUid'] == firebaseUid &&
          profileId == uid) {
        await _delete(profileId!);
      }
    }

    // Do not clear another account's session.
    final session = await _get('session::current');

    if (session?['uid'] == uid) {
      await clearSession();
    }

    await NotificationService.instance.cancelFocusCompletion();

    // Remove the marker only after every cleanup operation succeeds.
    final completedMarker = await _get(_accountDeletionMarkerId);

    if (completedMarker != null &&
        completedMarker['type'] == 'account_deletion_pending' &&
        completedMarker['uid'] == uid &&
        completedMarker['firebaseUid'] == firebaseUid &&
        completedMarker['firebaseDeletionConfirmed'] == true) {
      await _delete(_accountDeletionMarkerId);
    }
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

  // ----------------------------------------------------------
  // ----------------------------------------------------------
  // MY LIBRARY PIN SECURITY
  // ----------------------------------------------------------

  static const int _libraryPinIterations = 210000;
  static const String _libraryPinKdf = 'pbkdf2-sha256-210000';

  String _legacyLibraryPinHash(String pin, String salt) {
    return sha256.convert(utf8.encode('$salt:$pin')).toString();
  }

  Future<String> _libraryPinHash(String pin, String salt) async {
    final password = utf8.encode(pin);
    final saltBytes = base64Url.decode(salt);
    final hmac = Hmac(sha256, password);

    // PBKDF2 block index 1, encoded as big-endian 32-bit integer.
    var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(u);

    for (var iteration = 1; iteration < _libraryPinIterations; iteration++) {
      u = hmac.convert(u).bytes;

      for (var index = 0; index < result.length; index++) {
        result[index] ^= u[index];
      }

      // Yield periodically so PIN hashing does not monopolize the UI isolate.
      if (iteration % 4096 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    return result.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _constantTimePinCompare(String first, String second) {
    if (first.length != second.length) return false;

    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first.codeUnitAt(index) ^ second.codeUnitAt(index);
    }

    return difference == 0;
  }

  Future<bool> hasLibraryPin(String uid) async {
    final user = await getUser(uid);

    return user?['libraryPinHash'] is String &&
        (user?['libraryPinHash'] as String).isNotEmpty &&
        user?['libraryPinSalt'] is String &&
        (user?['libraryPinSalt'] as String).isNotEmpty;
  }

  Future<void> saveLibraryPin({
    required String uid,
    required String pin,
  }) async {
    await _requireCurrentAccountOwner(uid);
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError('PIN must contain exactly six digits.');
    }

    final user = await getUser(uid);
    if (user == null) {
      throw Exception('User profile not found.');
    }

    final random = math.Random.secure();
    final salt = base64Url.encode(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );

    final hash = await _libraryPinHash(pin, salt);

    await _put(uid, {
      ...user,
      'libraryPinSalt': salt,
      'libraryPinHash': hash,
      'libraryPinKdf': _libraryPinKdf,
      'libraryPinUpdatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<bool> verifyLibraryPin({
    required String uid,
    required String pin,
  }) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return false;

    final user = await getUser(uid);
    if (user == null) return false;

    final salt = user['libraryPinSalt'];
    final storedHash = user['libraryPinHash'];

    if (salt is! String || storedHash is! String) return false;

    // Migrate a previously saved legacy SHA-256 PIN after successful
    // verification. The old hash is never used for newly saved PINs.
    if (user['libraryPinKdf'] != _libraryPinKdf) {
      final legacyHash = _legacyLibraryPinHash(pin, salt);

      if (!_constantTimePinCompare(legacyHash, storedHash)) {
        return false;
      }

      await saveLibraryPin(uid: uid, pin: pin);
      return true;
    }

    final calculatedHash = await _libraryPinHash(pin, salt);
    return _constantTimePinCompare(calculatedHash, storedHash);
  }

  Future<void> removeLibraryPin(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final user = await getUser(uid);
    if (user == null) {
      throw Exception('User profile not found.');
    }

    final updated = Map<String, Object?>.from(user)
      ..remove('libraryPinSalt')
      ..remove('libraryPinHash')
      ..remove('libraryPinKdf')
      ..remove('libraryPinUpdatedAt');

    await _put(uid, updated);
  }

  Future<void> updateProfile({
    required String uid,
    required String firebaseUid,
    required String username,
    required String displayName,
    required String avatar,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final user = await _get(uid);

    if (user == null ||
        user['type'] != 'user' ||
        user['firebaseUid'] != firebaseUid) {
      throw Exception('Profile identity verification failed.');
    }

    final cleanUsername = username.trim();
    final cleanDisplayName = displayName.trim();

    if (cleanUsername.length < 3) {
      throw Exception('Username must be at least 3 characters.');
    }

    if (cleanDisplayName.isEmpty) {
      throw Exception('Display name cannot be empty.');
    }

    final updated = Map<String, Object?>.from(user);

    updated['username'] = cleanUsername;
    updated['displayName'] = cleanDisplayName;
    updated['avatar'] = avatar;
    updated['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(uid, updated);
  }
  // ----------------------------------------------------------
  // COLOR PREFERENCES
  // ----------------------------------------------------------

  Future<void> saveColor(String uid, int color) async {
    await _requireCurrentAccountOwner(uid);
    final previous = await _get('settings::$uid');

    if (previous != null &&
        (previous['type'] != 'settings' || previous['uid'] != uid)) {
      throw Exception('Settings ownership verification failed.');
    }

    await _put('settings::$uid', {
      ...?previous,
      'type': 'settings',
      'uid': uid,
      'color': color,
    });
  }

  Future<int?> loadColor(String uid) async {
    final settings = await _get('settings::$uid');

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      print('\n===== SYNCPACE LIVE SETTINGS DOCUMENT BEGIN =====');
      print(const JsonEncoder.withIndent('  ').convert(settings));
      print('===== SYNCPACE LIVE SETTINGS DOCUMENT END =====');
    }

    if (settings == null ||
        settings['type'] != 'settings' ||
        settings['uid'] != uid) {
      return null;
    }

    return (settings['color'] as num?)?.toInt();
  }

  // ----------------------------------------------------------
  // USER PREFERENCES
  // ----------------------------------------------------------

  Future<UserPreferences> loadPreferences(String uid) async {
    final settings = await _get('settings::$uid');

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      print('\n===== SYNCPACE LIVE SETTINGS DOCUMENT BEGIN =====');
      print(const JsonEncoder.withIndent('  ').convert(settings));
      print('===== SYNCPACE LIVE SETTINGS DOCUMENT END =====');
    }

    if (settings == null ||
        settings['type'] != 'settings' ||
        settings['uid'] != uid) {
      return UserPreferences.fromMap(null);
    }

    return UserPreferences.fromMap(settings);
  }

  Future<void> savePreferences({
    required String uid,
    required UserPreferences preferences,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final previous = await _get('settings::$uid');

    if (previous != null &&
        (previous['type'] != 'settings' || previous['uid'] != uid)) {
      throw Exception('Settings ownership verification failed.');
    }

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
    await _requireCurrentAccountOwner(uid);
    final documents = await _queryDocuments('task', uid: uid);

    print('\n===== SYNCPACE LIVE TASK DOCUMENTS BEGIN =====');
    print(const JsonEncoder.withIndent('  ').convert(documents));
    print('===== SYNCPACE LIVE TASK DOCUMENTS END =====');

    return documents
        .where((document) => document['uid'] == uid)
        .map(Task.fromMap)
        .toList();
  }

  Stream<List<Task>> watchTasks(String uid) {
    return _watch('task', uid, Task.fromMap);
  }

  // ----------------------------------------------------------
  // MY LIBRARY - INDEPENDENT TO-DO ITEMS
  // Kept separate from Planner tasks and note checklists.
  // ----------------------------------------------------------

  Stream<List<Task>> watchLibraryTodoTasks(String uid) {
    return _watch('library_todo', uid, Task.fromMap);
  }

  Future<void> saveLibraryTodoTask({
    String? id,
    required String uid,
    required String title,
    required String dueDate,
    required bool done,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final todoId =
        id ?? 'library_todo::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(todoId);

    if (previous != null &&
        (previous['type'] != 'library_todo' || previous['uid'] != uid)) {
      throw Exception('You cannot edit this task.');
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    await _put(todoId, {
      ...?previous,
      'type': 'library_todo',
      'id': todoId,
      'uid': uid,
      'title': title.trim(),
      'subject': '',
      'dueDate': dueDate,
      'dueTime': '',
      'priority': 'Medium',
      'reminder': false,
      'done': done,
      'createdAt': previous?['createdAt'] ?? now,
      'updatedAt': now,
    });
  }

  Future<void> setLibraryTodoTaskDone({
    required String uid,
    required String id,
    required bool done,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final task = await _get(id);

    if (task == null || task['type'] != 'library_todo' || task['uid'] != uid) {
      throw Exception('Task not found or access denied.');
    }

    await _put(id, {
      ...task,
      'done': done,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteLibraryTodoTask({
    required String uid,
    required String id,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final task = await _get(id);

    if (task == null || task['type'] != 'library_todo' || task['uid'] != uid) {
      return;
    }

    await _delete(id);
  }

  Future<void> refreshTaskNotifications(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final preferences = await loadPreferences(uid);
    final notificationService = NotificationService.instance;

    notificationService.configurePreferences(
      notificationsEnabled: preferences.notificationsEnabled,
      focusNotificationsEnabled: preferences.focusNotificationsEnabled,
      taskNotificationsEnabled: preferences.taskNotificationsEnabled,
      focusSound: preferences.focusSound,
      taskSound: preferences.taskSound,
      notificationVibration: preferences.notificationVibration,
    );

    final tasks = await _queryDocuments('task', uid: uid);

    for (final task in tasks) {
      await _syncTaskNotification(task);
    }
  }

  // ----------------------------------------------------------
  // TASK NOTIFICATION SYNCHRONIZATION
  // ----------------------------------------------------------

  Future<void> _syncTaskNotification(Json task) async {
    final taskId = task['id'] as String?;

    if (taskId == null || taskId.isEmpty) return;

    final storedTask = await _get(taskId);

    if (storedTask == null) {
      await NotificationService.instance.cancelTaskReminder(taskId);
      return;
    }

    if (storedTask['type'] != 'task' || storedTask['uid'] != task['uid']) {
      throw Exception('Task notification ownership verification failed.');
    }

    task = storedTask;

    final notificationService = NotificationService.instance;
    final uid = task['uid'] as String?;

    if (uid == null || uid.isEmpty) {
      await notificationService.cancelTaskReminder(taskId);
      return;
    }

    final preferences = await loadPreferences(uid);

    notificationService.configurePreferences(
      notificationsEnabled: preferences.notificationsEnabled,
      focusNotificationsEnabled: preferences.focusNotificationsEnabled,
      taskNotificationsEnabled: preferences.taskNotificationsEnabled,
      focusSound: preferences.focusSound,
      taskSound: preferences.taskSound,
      notificationVibration: preferences.notificationVibration,
    );

    if (!preferences.notificationsEnabled ||
        !preferences.taskNotificationsEnabled ||
        task['done'] == true ||
        task['reminder'] != true ||
        task['archivedAt'] != null ||
        task['deletedAt'] != null) {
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

    final dueDate = task['dueDate'] as String? ?? '';
    final dueTime = task['dueTime'] as String? ?? '';
    final isAllDay = task['isAllDay'] == true;

    final deadlineKey = '$dueDate|${isAllDay ? 'all-day' : dueTime}';
    final alreadyHandled = task['overdueAlertHandledFor'] == deadlineKey;

    await notificationService.scheduleTaskReminder(
      taskId: taskId,
      title: task['title'] as String? ?? 'Untitled task',
      dueDate: dueDate,
      dueTime: dueTime,
      reminderMinutesBeforeList: reminders,
      isAllDay: isAllDay,
      overdueAlreadyHandled: alreadyHandled,
    );

    // Persist the deadline key to prevent duplicate catch-up alerts.
    if (!alreadyHandled) {
      task['overdueAlertHandledFor'] = deadlineKey;
      await _put(taskId, task);
    }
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
    await _requireCurrentAccountOwner(uid);
    final taskId =
        id ?? 'task::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(taskId);

    if (previous != null &&
        (previous['type'] != 'task' || previous['uid'] != uid)) {
      throw Exception('You cannot edit this task.');
    }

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
      'archivedAt': previous?['archivedAt'],
      'deletedAt': previous?['deletedAt'],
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
    nextTask['archivedAt'] = null;
    nextTask['deletedAt'] = null;
    nextTask['createdAt'] = DateTime.now().millisecondsSinceEpoch;
    nextTask['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(nextId, nextTask);

    await _syncTaskNotification(nextTask);
  }

  // ----------------------------------------------------------
  // COMPLETE / RESTORE TASK
  // ----------------------------------------------------------

  Future<void> setTaskDone({
    required String uid,
    required String id,
    required bool done,
  }) async {
    final task = await _getOwnedPlannerTask(id, uid);

    if (task == null) {
      throw Exception('Task not found or access denied.');
    }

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
  // PLANNER TASK ARCHIVE / RECENTLY DELETED
  // ----------------------------------------------------------

  static const int _taskTrashRetentionDays = 30;

  Future<Json?> _getOwnedPlannerTask(String id, String uid) async {
    await _requireCurrentAccountOwner(uid);
    final task = await _get(id);

    if (task == null || task['type'] != 'task' || task['uid'] != uid) {
      return null;
    }

    return task;
  }

  Future<void> archiveTask({
    required String uid,
    required String taskId,
  }) async {
    final task = await _getOwnedPlannerTask(taskId, uid);
    if (task == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;

    task['archivedAt'] = now;
    task['deletedAt'] = null;
    task['updatedAt'] = now;

    await _put(taskId, task);
    await NotificationService.instance.cancelTaskReminder(taskId);
  }

  Future<void> restoreArchivedTask({
    required String uid,
    required String taskId,
  }) async {
    final task = await _getOwnedPlannerTask(taskId, uid);
    if (task == null) return;

    task['archivedAt'] = null;
    task['deletedAt'] = null;
    task['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(taskId, task);
    await _syncTaskNotification(task);
  }

  Future<void> restoreDeletedTask({
    required String uid,
    required String taskId,
  }) async {
    final task = await _getOwnedPlannerTask(taskId, uid);
    if (task == null) return;

    task['deletedAt'] = null;
    task['archivedAt'] = null;
    task['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    await _put(taskId, task);
    await _syncTaskNotification(task);
  }

  Future<void> deleteTask({
    required String uid,
    required String id,
  }) async {
    final task = await _getOwnedPlannerTask(id, uid);

    if (task == null) {
      throw Exception('Task not found or access denied.');
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    task['deletedAt'] = now;
    task['archivedAt'] = null;
    task['updatedAt'] = now;

    await _put(id, task);
    await NotificationService.instance.cancelTaskReminder(id);
  }

  Future<void> permanentlyDeleteTask({
    required String uid,
    required String taskId,
  }) async {
    final task = await _getOwnedPlannerTask(taskId, uid);
    if (task == null) return;

    await NotificationService.instance.cancelTaskReminder(taskId);
    await _delete(taskId);
  }

  Future<void> emptyDeletedTasks(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final tasks = await _queryDocuments('task', uid: uid);

    for (final task in tasks) {
      if (task['uid'] != uid || task['deletedAt'] == null) continue;

      final id = task['id'] as String?;
      if (id == null || id.isEmpty) continue;

      await NotificationService.instance.cancelTaskReminder(id);
      await _delete(id);
    }
  }

  Future<void> cleanupExpiredDeletedTasks(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final tasks = await _queryDocuments('task', uid: uid);
    final cutoff = DateTime.now()
        .subtract(const Duration(days: _taskTrashRetentionDays))
        .millisecondsSinceEpoch;

    for (final task in tasks) {
      if (task['uid'] != uid) continue;

      final deletedAt = (task['deletedAt'] as num?)?.toInt();
      if (deletedAt == null || deletedAt > cutoff) continue;

      final id = task['id'] as String?;
      if (id == null || id.isEmpty) continue;

      await NotificationService.instance.cancelTaskReminder(id);
      await _delete(id);
    }
  }

  // ----------------------------------------------------------
  // NOTES
  // ----------------------------------------------------------

  Future<List<Note>> notesOnce(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final documents = await _queryDocuments('note', uid: uid);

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
    double? fontSize,
    String? paragraphAlignment,
    List<Json>? highlights,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final noteId =
        id ?? 'note::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(noteId);

    if (previous != null &&
        (previous['type'] != 'note' || previous['uid'] != uid)) {
      throw Exception('You cannot edit this note.');
    }

    if (fontSize != null && (fontSize < 12 || fontSize > 24)) {
      throw Exception('Note font size must be between 12 and 24.');
    }

    const validAlignments = ['left', 'center', 'right', 'justify'];
    if (paragraphAlignment != null &&
        !validAlignments.contains(paragraphAlignment)) {
      throw Exception('Invalid note paragraph alignment.');
    }

    await _put(noteId, {
      ...?previous,
      'type': 'note',
      'id': noteId,
      'uid': uid,
      'title': title.trim(),
      'body': body.trim(),
      'isArchived': previous?['isArchived'] ?? false,
      'folderId': previous?['folderId'],
      'deletedAt': previous?['deletedAt'],
      'fontSize': fontSize ?? previous?['fontSize'] ?? 14,
      'paragraphAlignment':
          paragraphAlignment ?? previous?['paragraphAlignment'] ?? 'left',
      'isLocked': previous?['isLocked'] ?? false,
      'attachments': previous?['attachments'] ?? <Object?>[],
      'checklist': previous?['checklist'] ?? <Object?>[],
      'highlights': highlights ?? previous?['highlights'] ?? <Object?>[],
      'createdAt':
          previous?['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<Json?> _ownedNote(String id, String uid) async {
    await _requireCurrentAccountOwner(uid);
    final note = await _get(id);

    if (note == null || note['type'] != 'note' || note['uid'] != uid) {
      return null;
    }

    return note;
  }

  Future<void> updateNoteChecklist({
    required String uid,
    required String noteId,
    required List<Json> checklist,
  }) async {
    final note = await _ownedNote(noteId, uid);

    if (note == null) {
      throw Exception('Note not found or access denied.');
    }

    if (note['deletedAt'] != null || note['isArchived'] == true) {
      throw Exception(
          'Only active notes can have their checklist updated here.');
    }

    await _put(noteId, {
      ...note,
      'checklist':
          checklist.map((item) => Map<String, Object?>.from(item)).toList(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> setNoteArchived({
    required String uid,
    required String noteId,
    required bool archived,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) return;

    await _put(noteId, {
      ...note,
      'isArchived': archived,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> setNoteLocked({
    required String uid,
    required String noteId,
    required bool locked,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) {
      throw Exception('Note not found or access denied.');
    }

    if (locked && !await hasLibraryPin(uid)) {
      throw Exception('Set up a Library PIN before locking notes.');
    }

    await _put(noteId, {
      ...note,
      'isLocked': locked,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> moveNoteToFolder({
    required String uid,
    required String noteId,
    String? folderId,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) return;

    if (folderId != null) {
      final folder = await _get(folderId);

      if (folder == null ||
          folder['type'] != 'note_folder' ||
          folder['uid'] != uid) {
        throw Exception('The selected folder is not available.');
      }
    }

    await _put(noteId, {
      ...note,
      'folderId': folderId,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> moveNoteToRecentlyDeleted({
    required String uid,
    required String noteId,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) return;

    await _put(noteId, {
      ...note,
      'deletedAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> restoreNote({
    required String uid,
    required String noteId,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) return;

    await _put(noteId, {
      ...note,
      'deletedAt': null,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> permanentlyDeleteNote({
    required String uid,
    required String noteId,
  }) async {
    final note = await _ownedNote(noteId, uid);
    if (note == null) return;

    await _delete(noteId);
  }

  Future<void> emptyRecentlyDeleted(String uid) async {
    final notes = await notesOnce(uid);

    for (final note in notes) {
      if (note.deletedAt != null) {
        await permanentlyDeleteNote(uid: uid, noteId: note.id);
      }
    }
  }

  Future<void> cleanupExpiredDeletedNotes(String uid) async {
    final notes = await notesOnce(uid);
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;

    for (final note in notes) {
      if (note.deletedAt != null && note.deletedAt! <= cutoff) {
        await permanentlyDeleteNote(uid: uid, noteId: note.id);
      }
    }
  }

  // Legacy permanent-delete method with ownership validation.
  Future<void> deleteNote({
    required String uid,
    required String id,
  }) async {
    final note = await _ownedNote(id, uid);

    if (note == null) {
      throw Exception('Note not found or access denied.');
    }

    await _delete(id);
  }

  // ----------------------------------------------------------
  // WELLNESS CHECK-INS
  // ----------------------------------------------------------

  Future<List<CheckIn>> checkInsOnce(String uid) async {
    await _requireCurrentAccountOwner(uid);
    final documents = await _queryDocuments('checkin', uid: uid);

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
    await _requireCurrentAccountOwner(uid);
    final checkInId =
        id ?? 'checkin::${uid}_${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(checkInId);

    if (previous != null &&
        (previous['type'] != 'checkin' || previous['uid'] != uid)) {
      throw Exception('You cannot edit this check-in.');
    }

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

  Future<void> deleteCheckIn({
    required String uid,
    required String id,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final checkIn = await _get(id);

    if (checkIn == null ||
        checkIn['type'] != 'checkin' ||
        checkIn['uid'] != uid) {
      throw Exception('Check-in not found or access denied.');
    }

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
    await _requireCurrentAccountOwner(uid);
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
    await _requireCurrentAccountOwner(uid);
    final documents = await _queryDocuments('focuslog', uid: uid);

    return documents
        .where((document) => document['uid'] == uid)
        .map(FocusLog.fromMap)
        .toList();
  }

  Stream<List<FocusLog>> watchFocusLogs(String uid) {
    return _watch('focuslog', uid, FocusLog.fromMap);
  }

  // ----------------------------------------------------------
  // NOTIFICATION INBOX
  // ----------------------------------------------------------

  Future<void> saveNotification({
    required String uid,
    required String title,
    required String body,
    String category = 'general',
    String? id,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final notificationId = id ??
        'notification::${uid}_$createdAt-${DateTime.now().microsecondsSinceEpoch}';

    final previous = await _get(notificationId);

    if (previous != null &&
        (previous['type'] != 'notification' || previous['uid'] != uid)) {
      throw Exception('You cannot edit this notification.');
    }

    await _put(notificationId, {
      'type': 'notification',
      'uid': uid,
      'title': title,
      'body': body,
      'category': category,
      'createdAt': createdAt,
      'isRead': false,
    });
  }

  Stream<List<NotificationRecord>> watchNotifications(String uid) {
    return _watch('notification', uid, NotificationRecord.fromMap);
  }

  Future<void> deleteNotification({
    required String uid,
    required String notificationId,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final existing = await _get(notificationId);

    if (existing == null ||
        existing['type'] != 'notification' ||
        existing['uid'] != uid) {
      return;
    }

    await _delete(notificationId);
  }

  Future<void> markNotificationRead({
    required String uid,
    required String notificationId,
  }) async {
    await _requireCurrentAccountOwner(uid);
    final existing = await _get(notificationId);

    if (existing == null ||
        existing['type'] != 'notification' ||
        existing['uid'] != uid) {
      return;
    }

    await _put(notificationId, {
      ...existing,
      'type': 'notification',
      'uid': uid,
      'isRead': true,
    });
  }

  // ----------------------------------------------------------
  // SECURITY INCIDENT REPORTING (adapted to the existing syncpace DB)
  // ----------------------------------------------------------

  static const List<String> securityIncidentCategories = [
    'Someone used my account',
    'Lost or stolen device',
    'Suspicious message or link',
    'Unexpected account or data change',
    'Other security concern',
  ];

  Future<void> _requireCurrentAccountOwner(String uid) async {
    final authUser = FirebaseAuth.instance.currentUser;
    final cleanUid = uid.trim();

    if (authUser == null || !authUser.emailVerified || cleanUid.isEmpty) {
      throw StateError('Verified account required.');
    }

    final profile = await _get(cleanUid);

    if (profile == null ||
        profile['type'] != 'user' ||
        profile['firebaseUid'] != authUser.uid) {
      throw StateError('Account identity verification failed.');
    }
  }

  Future<String> reportSecurityIncident({
    required String uid,
    required String firebaseUid,
    required String category,
    required String description,
  }) async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null ||
        !authUser.emailVerified ||
        authUser.uid != firebaseUid) {
      throw StateError('Verified account required.');
    }

    await _requireCurrentAccountOwner(uid);

    if (!securityIncidentCategories.contains(category)) {
      throw ArgumentError('Invalid incident category.');
    }

    final cleanDescription = description
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
        .trim();

    if (cleanDescription.isEmpty || cleanDescription.length > 1000) {
      throw ArgumentError('Invalid incident description.');
    }

    final id =
        'security_incident::$uid::${DateTime.now().microsecondsSinceEpoch}';

    await _put(id, {
      'type': 'security_incident',
      'uid': uid,
      'firebaseUid': firebaseUid,
      'category': category,
      'description': cleanDescription,
      'status': 'open',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });

    await recordAuditEvent(
      event: 'security_incident_reported',
      result: 'success',
      uid: uid,
      firebaseUid: firebaseUid,
      metadata: {'category': category, 'incidentId': id},
    );

    try {
      return await FirestoreSecurityAlertService.instance.submitIncident(
        localIncidentId: id,
        category: category,
        description: cleanDescription,
      );
    } catch (_) {
      throw SecurityIncidentSyncException(id);
    }
  }

  Future<List<Json>> securityIncidentsOnce({required String uid}) async {
    await _requireCurrentAccountOwner(uid);
    if (uid.trim().isEmpty) {
      throw ArgumentError('A valid account UID is required.');
    }
    final reports = await _queryDocuments('security_incident', uid: uid);
    reports.sort((a, b) => ((b['createdAt'] as int?) ?? 0)
        .compareTo((a['createdAt'] as int?) ?? 0));
    return reports;
  }

  Future<void> _requireVerifiedAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('Verified administrator required.');
    }
    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? const <String, dynamic>{};
    if (claims['role'] != 'admin') {
      throw StateError('Administrator permission required.');
    }
  }

  /// Admin may review security metadata and incident reports only.
  /// This deliberately does not expose tasks, notes, focus logs or check-ins.
  Future<List<Json>> adminSecurityIncidentsOnce() async {
    await _requireVerifiedAdmin();
    final reports = await _queryDocuments('security_incident');
    reports.sort((a, b) => ((b['createdAt'] as int?) ?? 0)
        .compareTo((a['createdAt'] as int?) ?? 0));
    return reports;
  }

  Future<List<Json>> adminAuditLogsOnce({int limit = 200}) async {
    await _requireVerifiedAdmin();
    final safeLimit = limit < 1 ? 1 : (limit > 500 ? 500 : limit);
    final logs = await _queryDocuments('audit_log');
    logs.sort((a, b) => ((b['timestamp'] as int?) ?? 0)
        .compareTo((a['timestamp'] as int?) ?? 0));
    return logs.take(safeLimit).toList();
  }

  Future<void> updateSecurityIncidentStatus({
    required String incidentId,
    required String status,
  }) async {
    await _requireVerifiedAdmin();
    if (!{'open', 'investigating', 'closed'}.contains(status)) {
      throw ArgumentError('Invalid incident status.');
    }
    final report = await _get(incidentId);
    if (report == null || report['type'] != 'security_incident') return;
    final admin = FirebaseAuth.instance.currentUser!;
    await _put(incidentId, {
      ...report,
      'status': status,
      'reviewedByFirebaseUid': admin.uid,
      'reviewedAt': DateTime.now().millisecondsSinceEpoch,
    });
    await recordAuditEvent(
      event: 'security_incident_status_changed',
      result: 'success',
      firebaseUid: admin.uid,
      metadata: {'incidentId': incidentId, 'status': status},
    );
  }

  // ----------------------------------------------------------
  // DATABASE INFORMATION
  // ----------------------------------------------------------

  /// Returns aggregate account and incident counts for the Admin dashboard.
  /// Does not expose private student records.
  Future<Map<String, int>> adminDashboardStatsOnce() async {
    await _requireVerifiedAdmin();

    final users = await _queryDocuments('user');
    final incidents = await _queryDocuments('security_incident');

    final adminCount = users.where((user) => user['role'] == 'admin').length;

    final clientCount = users.where((user) => user['role'] == 'client').length;

    final openCount =
        incidents.where((incident) => incident['status'] == 'open').length;

    final investigatingCount = incidents
        .where((incident) => incident['status'] == 'investigating')
        .length;

    final closedCount =
        incidents.where((incident) => incident['status'] == 'closed').length;

    return {
      'totalUsers': users.length,
      'adminUsers': adminCount,
      'clientUsers': clientCount,
      'openIncidents': openCount,
      'investigatingIncidents': investigatingCount,
      'closedIncidents': closedCount,
    };
  }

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
