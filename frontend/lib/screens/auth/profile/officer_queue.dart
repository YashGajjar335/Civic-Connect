import 'package:flutter/material.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_detail_sheet.dart';
import 'package:civic_connect/screens/auth/explore/widgets/issue_severity_badge.dart';
import 'package:civic_connect/services/auth_session.dart';

/// Officer and moderator work list: every incident or only reopened ones,
/// filtered on the server by status, category and severity.
class OfficerQueuePage extends StatefulWidget {
  /// Opens on the Reopened tab when true.
  final bool startOnReopened;

  /// Creates an [OfficerQueuePage].
  const OfficerQueuePage({super.key, this.startOnReopened = false});

  @override
  State<OfficerQueuePage> createState() => _OfficerQueuePageState();
}

class _OfficerQueuePageState extends State<OfficerQueuePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.startOnReopened ? 1 : 0,
  )..addListener(_onTabChanged);

  IssueStatus? _status;
  IssueCategory _category = IssueCategory.all;
  IssueSeverity? _severity;
  late Future<List<ExploreIssue>> _rows = _load();

  bool get _reopenedOnly => _tabs.index == 1;
  bool get _hasFilters =>
      _status != null || _category != IssueCategory.all || _severity != null;

  void _onTabChanged() {
    if (!_tabs.indexIsChanging) _reload();
  }

  /// Fetches every page from `GET /issues`. The backend accepts the enum
  /// names (`inProgress`, `waterLeakage`) and normalizes them.
  Future<List<ExploreIssue>> _load() async {
    final rows = await AuthSession.client().pages(
      '/issues',
      'issues',
      query: {
        'sort': 'newest',
        if (_reopenedOnly) 'reopened': 'true',
        if (_status != null) 'status': _status!.name,
        if (_category != IssueCategory.all) 'category': _category.name,
        if (_severity != null) 'severity': _severity!.key,
      },
    );
    return rows.map(ExploreIssue.fromJson).toList();
  }

  void _reload() => setState(() => _rows = _load());

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Officer queue'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'All incidents'),
          Tab(text: 'Reopened'),
        ],
      ),
    ),
    body: Column(
      children: [
        _filters(),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _rows.catchError((_) => <ExploreIssue>[]);
            },
            child: FutureBuilder<List<ExploreIssue>>(
              future: _rows,
              builder: (context, snap) {
                if (snap.hasError) {
                  return _message(
                    'Could not load incidents.',
                    action: TextButton(
                      onPressed: _reload,
                      child: const Text('Retry'),
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final issues = snap.data!;
                if (issues.isEmpty) {
                  return _message(
                    _reopenedOnly
                        ? 'No reopened incidents need attention.'
                        : 'No incidents match these filters.',
                  );
                }
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: issues.length + 1,
                  separatorBuilder: (_, index) =>
                      index == 0 ? const SizedBox.shrink() : const Divider(height: 1),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Text(
                          '${issues.length} '
                          '${issues.length == 1 ? 'incident' : 'incidents'}',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      );
                    }
                    return _tile(issues[index - 1]);
                  },
                );
              },
            ),
          ),
        ),
      ],
    ),
  );

  /// Scrollable so the pull-to-refresh gesture still works on empty states.
  Widget _message(String text, {Widget? action}) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 120),
      Center(child: Text(text)),
      if (action != null) Center(child: action),
    ],
  );

  Widget _filters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    child: Row(
      children: [
        _menu<IssueStatus?>(
          label: _status?.label ?? 'Any status',
          active: _status != null,
          options: [
            (null, 'Any status'),
            for (final s in IssueStatus.values) (s, s.label),
          ],
          onSelected: (v) => _status = v,
        ),
        const SizedBox(width: 8),
        _menu<IssueCategory>(
          label: _category == IssueCategory.all
              ? 'Any category'
              : _category.label,
          active: _category != IssueCategory.all,
          options: [
            for (final c in IssueCategory.values)
              (c, c == IssueCategory.all ? 'Any category' : c.label),
          ],
          onSelected: (v) => _category = v,
        ),
        const SizedBox(width: 8),
        _menu<IssueSeverity?>(
          label: _severity == null ? 'Any severity' : _severity!.label,
          active: _severity != null,
          options: [
            (null, 'Any severity'),
            for (final s in IssueSeverity.values) (s, s.label),
          ],
          onSelected: (v) => _severity = v,
        ),
        if (_hasFilters) ...[
          const SizedBox(width: 4),
          TextButton(
            onPressed: () {
              _status = null;
              _category = IssueCategory.all;
              _severity = null;
              _reload();
            },
            child: const Text('Clear'),
          ),
        ],
      ],
    ),
  );

  Widget _menu<T>({
    required String label,
    required bool active,
    required List<(T, String)> options,
    required void Function(T value) onSelected,
  }) => PopupMenuButton<int>(
    tooltip: label,
    onSelected: (index) {
      onSelected(options[index].$1);
      _reload();
    },
    itemBuilder: (_) => [
      for (var i = 0; i < options.length; i++)
        PopupMenuItem(value: i, child: Text(options[i].$2)),
    ],
    child: Chip(
      avatar: Icon(
        Icons.filter_list,
        size: 16,
        color: active ? Theme.of(context).colorScheme.primary : null,
      ),
      label: Text(label),
      side: active
          ? BorderSide(color: Theme.of(context).colorScheme.primary)
          : null,
    ),
  );

  Widget _tile(ExploreIssue issue) => ListTile(
    leading: CircleAvatar(
      backgroundColor: issue.category.color.withValues(alpha: .12),
      child: Icon(issue.category.icon, color: issue.category.color),
    ),
    title: Text(issue.title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('${issue.code} · ${issue.status.label}'),
          IssueSeverityBadge(issue: issue),
          if (issue.reopens > 0)
            _pill(
              'Reopened ×${issue.reopens}',
              Icons.replay,
              Theme.of(context).colorScheme.error,
            ),
          if (issue.needsReview)
            _pill('Needs review', Icons.flag_outlined, Colors.orange.shade800),
          Text(
            issue.team ?? issue.address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: () async {
      await openIssue(context, issue.id);
      if (mounted) _reload();
    },
  );

  Widget _pill(String text, IconData icon, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
