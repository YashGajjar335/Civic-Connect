import 'package:flutter/material.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/report/bloc/report_cubit.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';

enum NearbyDecision { create, supported }

class NearbyReports extends StatefulWidget {
  const NearbyReports({super.key, required this.cubit, required this.pin});
  final ReportCubit cubit;
  final ReportLocationSelection pin;

  @override
  State<NearbyReports> createState() => _NearbyReportsState();
}

class _NearbyReportsState extends State<NearbyReports> {
  List<ExploreIssue>? issues;
  bool failed = false;
  String? saving, error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows = await widget.cubit.nearby(widget.pin);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (rows.isEmpty) {
        Navigator.pop(context, NearbyDecision.create);
      } else {
        setState(() => issues = rows);
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> support(ExploreIssue issue) async {
    setState(() {
      saving = issue.id;
      error = null;
    });
    try {
      if (!issue.isSupported) await widget.cubit.supportExisting(issue.id);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, NearbyDecision.supported);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = null;
          error = 'Could not save support. Please try again.';
        });
      }
    }
  }

  Widget card(ExploreIssue i) {
    final icon = Icon(i.category.icon, color: i.category.color, size: 32);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: i.imageUrl == null
                        ? icon
                        : Image.network(
                            i.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => icon,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i.code} · ${i.distanceMeters.round()} m from pin',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Text(
                        i.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('${i.category.label} · ${i.status.label}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (i.address.isNotEmpty)
              Text(i.address, style: const TextStyle(color: Colors.blueGrey)),
            if (i.description.isNotEmpty) Text(i.description),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: saving == null ? () => support(i) : null,
                icon: Icon(
                  i.isSupported
                      ? Icons.check_circle_outline
                      : Icons.thumb_up_outlined,
                ),
                label: Text(
                  saving == i.id
                      ? 'Saving…'
                      : i.isSupported
                      ? 'Already supported · Done'
                      : 'Support instead (${i.supporterCount})',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = issues;
    return PopScope(
      canPop: saving == null,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (failed) ...[
                const Text(
                  'Could not check nearby reports',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => failed = false);
                    load();
                  },
                  child: const Text('Try again'),
                ),
              ] else if (rows == null) ...[
                const Text(
                  'Checking reports within 100 m…',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ] else ...[
                const Text(
                  'Already reported?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                ),
                const Text(
                  'These incidents are within 100 m of your pin. Support a match or report a different problem.',
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    itemBuilder: (_, index) => card(rows[index]),
                  ),
                ),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 10),
              if (rows != null || failed)
                FilledButton.icon(
                  onPressed: saving == null
                      ? () => Navigator.pop(context, NearbyDecision.create)
                      : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Create new incident'),
                ),
              TextButton(
                onPressed: saving == null ? () => Navigator.pop(context) : null,
                child: const Text('Change location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
