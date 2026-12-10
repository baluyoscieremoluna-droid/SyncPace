import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../db/backup_service.dart';
import 'admin_security_review_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late Future<Map<String, int>> _stats;
  late Future<List<Map<String, Object?>>> _audit;
  late Future<List<BackupRecord>> _backupHistory;
  late Future<String> _backupPath;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _stats = DbService.instance.adminDashboardStatsOnce();
    _audit = DbService.instance.adminAuditLogsOnce(limit: 5);
    _backupHistory = BackupService.instance.listBackups();
    _backupPath = BackupService.instance.backupStoragePath();
  }

  Future<void> _refresh() async {
    setState(_reload);
    await Future.wait([_stats, _audit, _backupHistory, _backupPath]);
  }

  Future<void> _createDatabaseBackup() async {
    try {
      final record = await BackupService.instance.createBackup();
      if (!mounted) return;

      setState(_reload);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup created successfully: ${record.displaySize}'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $error')),
      );
    }
  }

  Future<void> _chooseBackupStorage() async {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opening backup folder picker...')),
    );

    try {
      final selectedPath = await FilePicker.getDirectoryPath(
        dialogTitle: 'Choose SyncPace Backup Storage Folder',
      );

      if (!mounted) return;

      if (selectedPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Folder picker was cancelled or returned no folder.'),
          ),
        );
        return;
      }

      await BackupService.instance.setBackupDirectory(selectedPath);

      if (!mounted) return;
      setState(_reload);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup storage folder updated successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup folder selection failed: $error'),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _showBackupHistory() async {
    List<BackupRecord> records;

    try {
      records = await BackupService.instance.listBackups();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load backup history: $error')),
      );
      return;
    }

    if (!mounted) return;

    final selected = await showDialog<BackupRecord>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Backup History'),
        content: SizedBox(
          width: double.maxFinite,
          child: records.isEmpty
              ? const Text('No database backups found yet.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index];
                    return ListTile(
                      leading: const Icon(Icons.backup_rounded),
                      title: Text(record.createdAt.toLocal().toString()),
                      subtitle: Text(record.displaySize),
                      trailing: IconButton(
                        tooltip: 'Restore this backup',
                        icon: const Icon(Icons.restore_rounded),
                        onPressed: () => Navigator.pop(dialogContext, record),
                      ),
                      onTap: () => Navigator.pop(dialogContext, record),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    if (!mounted || selected == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: const Text(
          'The current database will be replaced. '
          'A safety copy will be created before restoration. '
          'Make sure no other app activity is using the database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      await BackupService.instance.restoreBackup(selected.path);
      if (!mounted) return;

      setState(_reload);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Database restore completed.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $error')),
      );
    }
  }

  void _openSecurityReview() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AdminSecurityReviewScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!appState.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Access restricted.')),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SyncPace Admin'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Log out?'),
                  content: const Text(
                    'Are you sure you want to log out of your Admin account?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('No'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: const Text('Yes'),
                    ),
                  ],
                ),
              );

              if (!mounted || shouldLogout != true) return;

              await appState.logout();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Administration',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Manage and oversee the SyncPace system.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              Card(
                child: const ListTile(
                  leading: Icon(Icons.verified_user_rounded),
                  title: Text('Administrator access'),
                  subtitle: Text('Firebase-verified Admin role'),
                ),
              ),
              const SizedBox(height: 24),
              Text('Overview', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              FutureBuilder<Map<String, int>>(
                future: _stats,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Card(
                      child: ListTile(
                        leading: Icon(Icons.error_outline_rounded),
                        title: Text('Statistics unavailable'),
                        subtitle: Text(
                          'Admin authorization or database access '
                          'could not be verified.',
                        ),
                      ),
                    );
                  }

                  final data = snapshot.data!;

                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Total accounts',
                              value: data['totalUsers'] ?? 0,
                              icon: Icons.people_alt_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Admin accounts',
                              value: data['adminUsers'] ?? 0,
                              icon: Icons.admin_panel_settings_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Client accounts',
                              value: data['clientUsers'] ?? 0,
                              icon: Icons.person_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Open incidents',
                              value: data['openIncidents'] ?? 0,
                              icon: Icons.report_problem_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Incident report status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _StatusLine(
                                label: 'Open',
                                value: data['openIncidents'] ?? 0,
                              ),
                              _StatusLine(
                                label: 'Investigating',
                                value: data['investigatingIncidents'] ?? 0,
                              ),
                              _StatusLine(
                                label: 'Closed',
                                value: data['closedIncidents'] ?? 0,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              Text('Incident Reports', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.security_rounded),
                  title: const Text('Review incident reports'),
                  subtitle: const Text(
                    'Inspect reports and update their status.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openSecurityReview,
                ),
              ),
              const SizedBox(height: 28),
              Text('Recent Activity', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Security and administrative event metadata only.',
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Map<String, Object?>>>(
                future: _audit,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LinearProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return const Card(
                      child: ListTile(
                        title: Text('Activity unavailable'),
                      ),
                    );
                  }

                  final rows = snapshot.data ?? [];

                  if (rows.isEmpty) {
                    return const Card(
                      child: ListTile(
                        leading: Icon(Icons.history_rounded),
                        title: Text('No recent activity'),
                      ),
                    );
                  }

                  return Card(
                    child: Column(
                      children: rows.map((row) {
                        return ListTile(
                          leading: const Icon(Icons.history_rounded),
                          title: Text(
                            (row['event'] ?? 'Activity').toString(),
                          ),
                          subtitle: Text(
                            'Result: ${(row['result'] ?? 'recorded')}',
                          ),
                          trailing: Text(
                            _formatTime(row['timestamp']),
                            style: theme.textTheme.bodySmall,
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              Text('System Management', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.backup_rounded),
                      title: const Text('Create Database Backup'),
                      subtitle: const Text(
                        'Create a copy of the local SyncPace database.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: BackupService.instance.isBusy
                          ? null
                          : _createDatabaseBackup,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.history_rounded),
                      title: const Text('Backup History'),
                      subtitle: FutureBuilder<List<BackupRecord>>(
                        future: _backupHistory,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Text('Loading backup history...');
                          }

                          if (snapshot.hasError) {
                            return const Text(
                              'History unavailable. Tap to retry.',
                            );
                          }

                          final count = snapshot.data?.length ?? 0;
                          return Text(
                            '$count backup${count == 1 ? '' : 's'} available. '
                            'Tap to view or restore.',
                          );
                        },
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _showBackupHistory,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.folder_open_rounded),
                      title: const Text('Backup Storage'),
                      onTap: _chooseBackupStorage,
                      subtitle: FutureBuilder<String>(
                        future: _backupPath,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Text('Loading storage location...');
                          }

                          if (snapshot.hasError || !snapshot.hasData) {
                            return const Text(
                              'Storage location unavailable.',
                            );
                          }

                          return SelectableText(snapshot.data!);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(Object? value) {
    if (value is! int) return '';

    final date = DateTime.fromMillisecondsSinceEpoch(value).toLocal();

    return '${date.month}/${date.day} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 25),
            const SizedBox(height: 12),
            Text(
              value.toString(),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
