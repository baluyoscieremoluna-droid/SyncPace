import 'dart:io';

import 'package:cbl/cbl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';

import 'db_service.dart';

class BackupRecord {
  const BackupRecord({
    required this.path,
    required this.createdAt,
    required this.sizeBytes,
  });

  final String path;
  final DateTime createdAt;
  final int sizeBytes;

  String get displaySize {
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
  }
}

class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  Future<File> _backupLocationFile() async {
    final documents = await getApplicationDocumentsDirectory();
    return File(
      '${documents.path}${Platform.pathSeparator}.syncpace_backup_location',
    );
  }

  Future<File> _backupLocationsFile() async {
    final documents = await getApplicationDocumentsDirectory();
    return File(
      '${documents.path}${Platform.pathSeparator}.syncpace_backup_locations',
    );
  }

  Future<List<String>> _knownBackupPaths() async {
    final paths = <String>{};
    final documents = await getApplicationDocumentsDirectory();

    paths.add(
      Directory(
        '${documents.path}${Platform.pathSeparator}SyncPaceBackups',
      ).absolute.path,
    );
    paths.add((await getBackupDirectory()).absolute.path);

    final file = await _backupLocationsFile();
    if (await file.exists()) {
      for (final line in await file.readAsLines()) {
        final value = line.trim();
        if (value.isNotEmpty) {
          paths.add(Directory(value).absolute.path);
        }
      }
    }
    return paths.toList();
  }

  Future<Directory> getBackupDirectory() async {
    final locationFile = await _backupLocationFile();

    if (await locationFile.exists()) {
      final savedPath = (await locationFile.readAsString()).trim();

      if (savedPath.isNotEmpty) {
        final selected = Directory(savedPath);
        if (await selected.exists()) return selected;
      }
    }

    final documents = await getApplicationDocumentsDirectory();
    return Directory(
      '${documents.path}${Platform.pathSeparator}SyncPaceBackups',
    );
  }

  Future<void> setBackupDirectory(String path) async {
    final selected = Directory(path);
    if (!await selected.exists()) {
      throw StateError('The selected backup folder does not exist.');
    }

    // Verify that SyncPace can write to the selected folder.
    final probe = File(
      '${selected.path}${Platform.pathSeparator}.syncpace_write_test',
    );

    try {
      await probe.writeAsString('SyncPace storage test', flush: true);
      await probe.delete();
    } catch (error) {
      throw StateError('Cannot write to the selected folder: $error');
    }

    final locationFile = await _backupLocationFile();
    await locationFile.writeAsString(selected.absolute.path, flush: true);

    final locationsFile = await _backupLocationsFile();
    final known = <String>{};

    if (await locationsFile.exists()) {
      known.addAll(
        (await locationsFile.readAsLines())
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty),
      );
    }

    final documents = await getApplicationDocumentsDirectory();
    known.add(
      Directory(
        '${documents.path}${Platform.pathSeparator}SyncPaceBackups',
      ).absolute.path,
    );
    known.add(selected.absolute.path);

    await locationsFile.writeAsString(known.join('\n'), flush: true);
  }

  Future<String> backupStoragePath() async {
    return (await getBackupDirectory()).path;
  }

  String get backupStorageLabel => 'App Documents / SyncPaceBackups';

  String _timestamp() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');

    return '${now.year}${two(now.month)}${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  }

  Future<List<BackupRecord>> listBackups() async {
    final records = <String, BackupRecord>{};

    for (final path in await _knownBackupPaths()) {
      final directory = Directory(path);
      if (!await directory.exists()) continue;

      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! Directory ||
            !entity.path.endsWith('.cblite2') ||
            entity.path.contains('_safety_')) {
          continue;
        }

        try {
          final size = await _directorySize(entity);
          if (size <= 0) continue;

          records[entity.absolute.path] = BackupRecord(
            path: entity.path,
            createdAt: (await entity.stat()).modified,
            sizeBytes: size,
          );
        } catch (_) {
          // Ignore inaccessible or incomplete backup folders.
        }
      }
    }

    final result = records.values.toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<void> _recordAdminAudit({
    required String event,
    required String result,
    Map<String, Object?> metadata = const {},
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError(
          'A signed-in administrator is required for audit logging.');
    }

    final token = await user.getIdTokenResult();
    if (token.claims?['role'] != 'admin') {
      throw StateError(
          'Administrator permission is required for backup operations.');
    }

    await DbService.instance.recordAuditEvent(
      event: event,
      result: result,
      firebaseUid: user.uid,
      metadata: metadata,
    );
  }

  Future<BackupRecord> createBackup() async {
    if (_isBusy) {
      throw StateError('A backup operation is already running.');
    }

    _isBusy = true;

    try {
      final dbPath = await DbService.instance.backupDatabasePath();

      if (dbPath == null || dbPath.isEmpty) {
        throw StateError('Couchbase Lite did not provide a database path.');
      }

      final source = File(dbPath);
      final sourceDirectory = Directory(dbPath);

      if (!await source.exists() && !await sourceDirectory.exists()) {
        throw StateError(
            'The active Couchbase Lite database was not found: $dbPath');
      }

      final destinationRoot = await getBackupDirectory();
      await destinationRoot.create(recursive: true);

      final backupName = 'syncpace_backup_${_timestamp()}';
      final destination = Directory(
        '${destinationRoot.path}${Platform.pathSeparator}$backupName.cblite2',
      );

      if (await destination.exists()) {
        throw StateError('A backup with this name already exists.');
      }

      await Database.copy(
        from: dbPath,
        name: backupName,
        config: DatabaseConfiguration(directory: destinationRoot.path),
      );

      if (!await destination.exists()) {
        throw StateError(
            'Couchbase Lite did not create the expected backup directory.');
      }

      final backupSize = await _directorySize(destination);

      if (backupSize <= 0) {
        await destination.delete(recursive: true);
        throw StateError('Backup validation failed: the backup is empty.');
      }

      final completedBackup = BackupRecord(
        path: destination.path,
        createdAt: DateTime.now(),
        sizeBytes: backupSize,
      );

      await _recordAdminAudit(
        event: 'database_backup_created',
        result: 'success',
        metadata: {
          'backupName': destination.path.split(Platform.pathSeparator).last,
          'backupSizeBytes': completedBackup.sizeBytes,
          'backupTimestamp': completedBackup.createdAt.millisecondsSinceEpoch,
        },
      );

      return completedBackup;
    } catch (error, stackTrace) {
      try {
        await _recordAdminAudit(
          event: 'database_backup_failed',
          result: 'failed',
        );
      } catch (_) {
        // Preserve the original backup error.
      }

      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      _isBusy = false;
    }
  }

  Future<void> restoreBackup(String backupPath) async {
    if (_isBusy) {
      throw StateError('A backup operation is already running.');
    }

    _isBusy = true;

    var closed = false;
    var safetyCopyCreated = false;

    Directory? current;
    Directory? safetyCopy;
    Directory? selected;

    Object? failure;
    StackTrace? failureStack;

    try {
      selected = Directory(backupPath).absolute;

      if (!selected.path.endsWith('.cblite2') || !await selected.exists()) {
        throw ArgumentError(
          'The selected backup folder is unavailable or invalid.',
        );
      }

      final selectedSize = await _directorySize(selected);
      if (selectedSize <= 0) {
        throw StateError('The selected backup is empty or incomplete.');
      }
      final dbPath = await DbService.instance.backupDatabasePath();

      if (dbPath == null || dbPath.isEmpty) {
        throw StateError('The active database path is unavailable.');
      }

      current = Directory(dbPath);
      final backupRoot = await getBackupDirectory();

      if (!await current.exists()) {
        throw StateError(
          'The active database directory does not exist at: $dbPath',
        );
      }

      if (selected.path == current.absolute.path) {
        throw ArgumentError(
          'The selected backup is the active database.',
        );
      }

      await backupRoot.create(recursive: true);

      safetyCopy = Directory(
        '${backupRoot.path}${Platform.pathSeparator}'
        'syncpace_safety_${_timestamp()}.cblite2',
      );

      await _recordAdminAudit(
        event: 'database_restore_started',
        result: 'initiated',
        metadata: {
          'backupName': selected.path.split(Platform.pathSeparator).last,
          'backupTimestamp': DateTime.now().millisecondsSinceEpoch,
        },
      );

      await DbService.instance.closeForBackup();
      closed = true;

      await _copyDirectory(current, safetyCopy);
      safetyCopyCreated = true;

      await _deleteDirectoryContents(current);
      await _copyDirectory(selected, current);

      final restoredSize = await _directorySize(current);

      if (restoredSize == 0) {
        throw StateError('Restored database validation failed.');
      }
    } catch (error, stackTrace) {
      failure = error;
      failureStack = stackTrace;

      if (closed &&
          safetyCopyCreated &&
          current != null &&
          safetyCopy != null) {
        try {
          await _deleteDirectoryContents(current);
          await _copyDirectory(safetyCopy, current);
        } catch (rollbackError) {
          failure = StateError(
            'Restore failed and automatic rollback also failed. '
            'Safety copy is preserved at ${safetyCopy.path}. '
            'Rollback error: $rollbackError',
          );
          failureStack = StackTrace.current;
        }
      }
    } finally {
      if (closed) {
        try {
          await DbService.instance.reopenAfterBackup();
        } catch (error, stackTrace) {
          failure ??= error;
          failureStack ??= stackTrace;
        }
      }

      _isBusy = false;
    }

    if (failure != null) {
      try {
        await _recordAdminAudit(
          event: 'database_restore_failed',
          result: 'failed',
        );
      } catch (_) {
        // Preserve the original restore or reopen error.
      }

      Error.throwWithStackTrace(failure, failureStack!);
    }

    final restoredSize = await _directorySize(current!);

    await _recordAdminAudit(
      event: 'database_restore_succeeded',
      result: 'success',
      metadata: {
        'backupName': selected!.path.split(Platform.pathSeparator).last,
        'backupSizeBytes': restoredSize,
        'backupTimestamp': DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  Future<void> _copyDirectory(
    Directory source,
    Directory destination,
  ) async {
    await destination.create(recursive: true);

    await for (final entity in source.list(followLinks: false)) {
      final name = entity.uri.pathSegments.last;
      final target = '${destination.path}${Platform.pathSeparator}$name';

      if (entity is Directory) {
        await _copyDirectory(entity, Directory(target));
      } else if (entity is File) {
        await entity.copy(target);
      } else if (entity is Link) {
        throw StateError(
            'Symbolic links are not supported in database backups.');
      }
    }
  }

  Future<void> _deleteDirectoryContents(Directory directory) async {
    if (!await directory.exists()) return;

    await for (final entity in directory.list(followLinks: false)) {
      await entity.delete(recursive: true);
    }
  }

  Future<int> _directorySize(Directory directory) async {
    var total = 0;

    await for (final entity in directory.list(recursive: true)) {
      if (entity is File) {
        total += await entity.length();
      }
    }

    return total;
  }
}
