import 'package:material_ui/material_ui.dart';
import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../security/security_policy.dart';

class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key});

  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}

class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  final _description = TextEditingController();
  String _category = DbService.securityIncidentCategories.first;
  bool _sending = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final description = _description.text.trim();
    if (description.isEmpty || description.length > 1000) {
      _message('Enter a description (up to 1,000 characters).');
      return;
    }
    setState(() => _sending = true);
    try {
      await DbService.instance.reportSecurityIncident(
        uid: appState.uid,
        firebaseUid: appState.firebaseUid,
        category: _category,
        description: description,
      );
      _description.clear();
      if (mounted) _message('Your security concern was submitted.');
    } on SecurityIncidentSyncException {
      _description.clear();
      if (mounted) {
        _message(
          'Your report was saved on this device, but could not reach the administrator. Please try again later.',
        );
      }
    } catch (_) {
      if (mounted) {
        _message('We could not save your report. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security Center')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(SyncPaceSecurityPolicy.title,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...SyncPaceSecurityPolicy.notices.map((notice) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified_user_outlined, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(notice)),
                    ]),
              )),
          const Divider(height: 32),
          Text('Report a security concern',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
              'Do not include passwords, verification codes, or private study content.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Concern type'),
            items: DbService.securityIncidentCategories
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: _sending
                ? null
                : (value) => setState(() => _category = value ?? _category),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLength: 1000,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'What happened?',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _sending ? null : _submit,
            icon: const Icon(Icons.report_outlined),
            label: Text(_sending ? 'Submitting...' : 'Submit report'),
          ),
          const SizedBox(height: 24),
          Text('My submitted reports',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, Object?>>>(
            future: DbService.instance.securityIncidentsOnce(uid: appState.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError)
                return const Text('Reports could not be loaded.');
              final reports = snapshot.data ?? const [];
              if (reports.isEmpty)
                return const Text('You have not submitted any reports.');
              return Column(
                  children: reports
                      .map((report) => Card(
                            child: ListTile(
                              leading: const Icon(Icons.flag_outlined),
                              title: Text(
                                  (report['category'] ?? 'Security concern')
                                      .toString()),
                              subtitle: Text(
                                  'Status: ${(report['status'] ?? 'open').toString()}'),
                              trailing: Text(_date(report['createdAt'])),
                            ),
                          ))
                      .toList());
            },
          ),
        ],
      ),
    );
  }

  String _date(Object? value) {
    if (value is! int) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(value).toLocal();
    return '${date.month}/${date.day}/${date.year}';
  }
}
