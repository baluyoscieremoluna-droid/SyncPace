import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../db/db_service.dart';
import '../../services/firestore_security_alert_service.dart';

class AdminSecurityReviewScreen extends StatefulWidget {
  const AdminSecurityReviewScreen({super.key});
  @override
  State<AdminSecurityReviewScreen> createState() =>
      _AdminSecurityReviewScreenState();
}

class _AdminSecurityReviewScreenState extends State<AdminSecurityReviewScreen> {
  late Future<List<Map<String, Object?>>> _incidents;
  late Future<List<Map<String, Object?>>> _audit;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _incidents = FirestoreSecurityAlertService.instance.getAdminIncidents();
    _audit = DbService.instance.adminAuditLogsOnce();
  }

  Future<void> _changeStatus(String id, String status) async {
    try {
      await FirestoreSecurityAlertService.instance.updateIncidentStatus(
        incidentId: id,
        status: status,
      );

      await DbService.instance.recordAuditEvent(
        event: 'security_incident_status_changed',
        result: 'success',
        firebaseUid: FirebaseAuth.instance.currentUser!.uid,
        metadata: {'incidentId': id, 'status': status},
      );

      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incident status updated.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update incident status.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Security Review'), actions: [
          IconButton(
              onPressed: () => setState(_reload),
              icon: const Icon(Icons.refresh)),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Security incidents',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _incidents,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const LinearProgressIndicator();
              if (snapshot.hasError)
                return const Text(
                    'Incident records are unavailable or Admin access could not be verified.');
              final rows = snapshot.data ?? const [];
              if (rows.isEmpty) return const Text('No reported incidents.');
              return Column(
                  children: rows.map((row) {
                final id = (row['id'] ?? '').toString();
                final status = (row['status'] ?? 'open').toString();
                return Card(
                    child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                (row['category'] ?? 'Security concern')
                                    .toString(),
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text((row['description'] ?? '').toString()),
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(child: Text('Status: $status')),
                              PopupMenuButton<String>(
                                onSelected: (value) => _changeStatus(id, value),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'open', child: Text('Open')),
                                  PopupMenuItem(
                                      value: 'investigating',
                                      child: Text('Investigating')),
                                  PopupMenuItem(
                                      value: 'closed', child: Text('Closed')),
                                ],
                              ),
                            ]),
                          ],
                        )));
              }).toList());
            },
          ),
          const Divider(height: 32),
          Text('Audit activity', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
              'Metadata only. This view does not provide access to private study records.'),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _audit,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const LinearProgressIndicator();
              if (snapshot.hasError)
                return const Text(
                    'Audit records are unavailable or Admin access could not be verified.');
              final rows = snapshot.data ?? const [];
              if (rows.isEmpty) return const Text('No audit events found.');
              return Column(
                  children: rows
                      .map((row) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.history),
                            title:
                                Text((row['event'] ?? 'Activity').toString()),
                            subtitle: Text(
                                'Result: ${(row['result'] ?? 'recorded')}'),
                            trailing: Text(_time(row['timestamp'])),
                          ))
                      .toList());
            },
          ),
        ]),
      );

  String _time(Object? value) {
    if (value is! int) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(value).toLocal();
    return '${d.month}/${d.day} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
