import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';

class ReportsPage extends StatefulWidget {
  final bool queue;
  const ReportsPage({super.key, this.queue = false});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late Future<List<Map<String, dynamic>>> rows = load();
  Future<List<Map<String, dynamic>>> load() => AuthSession.client().pages(
    widget.queue ? '/issues' : '/users/me/issues',
    'issues',
  );
  void reload() => setState(() => rows = load());
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.queue ? 'Officer queue' : 'My reports'),
      actions: [IconButton(onPressed: reload, icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder(
      future: rows,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: TextButton(
              onPressed: reload,
              child: const Text('Could not load reports. Retry'),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.data!.isEmpty) {
          return const Center(child: Text('No reports yet'));
        }
        return ListView.builder(
          itemCount: snap.data!.length,
          itemBuilder: (context, index) {
            final issue = ExploreIssue.fromJson(snap.data![index]);
            return ListTile(
              leading: Icon(issue.category.icon, color: issue.category.color),
              title: Text(issue.title),
              subtitle: Text(
                '${issue.code} · ${issue.status.label} · ${issue.team ?? issue.address}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await openIssue(context, issue.id);
                if (mounted) reload();
              },
            );
          },
        );
      },
    ),
  );
}

class AlertPreferences extends StatefulWidget {
  const AlertPreferences({super.key});
  @override
  State<AlertPreferences> createState() => _AlertPreferencesState();
}

class _AlertPreferencesState extends State<AlertPreferences> {
  final api = AuthSession.client();
  Map<String, dynamic>? values;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await api.get('/users/me/alert-settings');
      if (mounted) setState(() => values = Map.from(response.data['data']));
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Alert settings unavailable. Check the API connection and version.',
        );
      }
    }
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not complete this action. Check permissions and connection.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = values;
    return Scaffold(
      appBar: AppBar(title: const Text('Alert settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (v == null && error == null) const LinearProgressIndicator(),
          if (v == null && error != null)
            TextButton(onPressed: load, child: const Text('Retry')),
          if (v != null) ...[
            for (final item in const {
              'near': 'Nearby issues',
              'places': 'Saved places',
              'updates': 'Repair updates',
              'digest': 'Quiet inbox',
            }.entries)
              SwitchListTile(
                title: Text(item.value),
                subtitle: item.key == 'digest'
                    ? const Text('Hide the unread badge')
                    : null,
                value: v[item.key],
                onChanged: busy ? null : (b) => setState(() => v[item.key] = b),
              ),
            DropdownButtonFormField<int>(
              initialValue: v['radiusMeters'],
              hint: const Text('Use individual place radii'),
              decoration: const InputDecoration(labelText: 'Alert radius'),
              items: [
                for (final n in <int>{
                  250,
                  500,
                  1000,
                  2000,
                  if (v['radiusMeters'] != null) v['radiusMeters'],
                })
                  DropdownMenuItem(value: n, child: Text('$n m')),
              ],
              onChanged: busy ? null : (n) => v['radiusMeters'] = n,
            ),
            const SizedBox(height: 16),
            const Text(
              'Nearby alerts use a fixed point. Your coordinates are saved on the server when you tap Save.',
            ),
            if (v['latitude'] != null)
              ListTile(
                title: Text("${v['latitude']}, ${v['longitude']}"),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          v['latitude'] = null;
                          v['longitude'] = null;
                        }),
                ),
              ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      final pos = await const GeolocatorLocationService()
                          .getCurrentLocation();
                      if (!pos.hasCoordinates) {
                        throw StateError('Location unavailable');
                      }
                      v['latitude'] = pos.latitude;
                      v['longitude'] = pos.longitude;
                      v['near'] = true;
                    }),
              child: const Text('Use current location'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await api.patch(
                        '/users/me/alert-settings',
                        body: {
                          for (final entry in v.entries)
                            if (entry.value != null) entry.key: entry.value,
                          if (v['latitude'] == null) 'clearLocation': true,
                        },
                      );
                      if (mounted) Navigator.pop(this.context, true);
                    }),
              child: const Text('Save'),
            ),
          ],
        ],
      ),
    );
  }
}
