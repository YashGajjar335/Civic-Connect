import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:civic_connect/utils/api/api_const.dart';

part 'incident_community.dart';
part 'incident_vote.dart';

const _purple = Color(0xff7045ed);
const _ink = Color(0xff16182f);
const _muted = Color(0xff60647b);
const _line = Color(0xffe6e6f1);

Future<void> showExploreIssueDetailSheet({
  required BuildContext context,
  required ExploreCubit cubit,
  required String issueId,
}) async {
  final role = context.read<AuthSessionCubit?>()?.state.user?.role;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<ExploreCubit, ExploreState>(
          builder: (context, state) {
            final issue = state.allIssues
                .where((v) => v.id == issueId)
                .firstOrNull;
            if (issue == null) {
              return Scaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Incident unavailable')),
              );
            }
            return _IncidentPage(issue, role);
          },
        ),
      ),
    ),
  );
}

void _error(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> openIssue(BuildContext context, String id) async {
  final cubit = ExploreCubit(ExploreRepo(AuthSession.client()));
  try {
    await cubit.loadDetail(id);
    if (context.mounted) {
      await showExploreIssueDetailSheet(
        context: context,
        cubit: cubit,
        issueId: id,
      );
    }
  } catch (_) {
    if (context.mounted) _error(context, 'Could not open this report.');
  } finally {
    await cubit.close();
  }
}

class _IncidentPage extends StatefulWidget {
  final ExploreIssue issue;
  final String? role;
  const _IncidentPage(this.issue, this.role);
  @override
  State<_IncidentPage> createState() => _IncidentPageState();
}

class _IncidentPageState extends State<_IncidentPage> {
  Timer? timer;
  bool refreshing = false;
  @override
  void initState() {
    super.initState();
    unawaited(loadCommunity());
    timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (!mounted || busy || refreshing || widget.issue.voting == null) return;
      final data = widget.issue.voting!;
      if (data['result'] != null) {
        if (data['reopenAt'] != null) setState(() {});
        return;
      }
      refreshing = true;
      try {
        await context.read<ExploreCubit>().refreshVote(widget.issue.id);
      } catch (_) {
        if (mounted) setState(() {});
      } finally {
        refreshing = false;
      }
    });
  }

  @override
  void dispose() {
    message.dispose();
    timer?.cancel();
    super.dispose();
  }

  Future<void> reopen() async {
    String note = '';
    XFile? file;
    final issue = widget.issue;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) {
          Future<void> pick(bool video) async {
            try {
              final picked = video
                  ? await ImagePicker().pickVideo(source: ImageSource.gallery)
                  : await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1600,
                      imageQuality: 80,
                    );
              if (picked != null && ctx.mounted) change(() => file = picked);
            } catch (_) {
              if (ctx.mounted) _error(ctx, 'Unable to select evidence.');
            }
          }

          return AlertDialog(
            title: Text('Reopen ${issue.code}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    issue.isMine
                        ? 'Attach a new photo or MP4 to challenge the closure.'
                        : 'Attach new evidence or independently describe what you observed in at least 10 characters.',
                  ),
                  TextField(
                    maxLength: 500,
                    maxLines: 3,
                    onChanged: (v) => change(() => note = v.trim()),
                    decoration: const InputDecoration(
                      labelText: 'What is still wrong?',
                    ),
                  ),
                  Wrap(
                    children: [
                      TextButton.icon(
                        onPressed: () => pick(false),
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Photo'),
                      ),
                      TextButton.icon(
                        onPressed: () => pick(true),
                        icon: const Icon(Icons.movie_outlined),
                        label: const Text('MP4'),
                      ),
                    ],
                  ),
                  Text(file?.name ?? 'Up to 5 MB'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: file == null && (issue.isMine || note.length < 10)
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Reopen'),
              ),
            ],
          );
        },
      ),
    );
    if (accepted == true && mounted) {
      await submit({
        'round': issue.round,
        'note': note,
        'reopen': true,
      }, photo: file);
    }
  }

  bool busy = false;
  Future<void> submit(
    Map<String, dynamic> fields, {
    bool officer = false,
    XFile? photo,
  }) async {
    if (busy) return;
    final cubit = context.read<ExploreCubit>();
    final issue = widget.issue;
    setState(() => busy = true);
    try {
      if (photo != null) {
        fields['imageUrl'] = await AuthSession.client().uploadPhoto(
          await photo.readAsBytes(),
          photo.name,
        );
      }
      await cubit.updateIssue(issue, fields, officer: officer);
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Update failed'),
            content: Text(
              e is ApiException
                  ? e.message
                  : 'Check your connection and retry.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit() async {
    final issue = widget.issue;
    const stages = {
      'open': 'Open',
      'in_progress': 'In progress',
      'repair_submitted': 'Repair submitted',
      'unconfirmed': 'Unconfirmed',
      'resolved': 'Resolved',
      'disputed': 'Disputed',
    };
    var status = stages.keys.firstWhere(
      (k) => IssueStatus.fromKey(k) == issue.status,
    );
    var team = issue.team ?? '', note = '';
    var severity = issue.severity;
    var confirmSeverity = false;
    XFile? photo;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text('Update ${issue.code}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  isExpanded: true,
                  items: [
                    for (final item in stages.entries)
                      DropdownMenuItem(
                        value: item.key,
                        child: Text(item.value),
                      ),
                  ],
                  onChanged: (v) => refresh(() => status = v!),
                ),
                DropdownButtonFormField<IssueSeverity>(
                  initialValue: severity,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: [
                    for (final s in IssueSeverity.values)
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (v) => refresh(() => severity = v!),
                ),
                if (!issue.severityVerified && severity == issue.severity)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: confirmSeverity,
                    title: Text('Confirm ${issue.severity.label} severity'),
                    onChanged: (v) => refresh(() => confirmSeverity = v!),
                  ),
                TextFormField(
                  initialValue: team,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Assigned team'),
                  onChanged: (v) => team = v.trim(),
                ),
                TextFormField(
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Progress note'),
                  onChanged: (v) => refresh(() => note = v.trim()),
                ),
                if (needsProof(status))
                  Text(
                    photo == null || note.isEmpty
                        ? 'Resolving needs a photo taken after the repair and a note.'
                        : 'Photo proof attached.',
                    style: TextStyle(
                      fontSize: 12,
                      color: photo == null || note.isEmpty
                          ? Colors.red.shade700
                          : _muted,
                    ),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    photo == null ? 'Attach evidence' : 'Replace evidence',
                  ),
                  onPressed: () async {
                    final file = await choosePhoto(ctx);
                    if (file != null && ctx.mounted) {
                      refresh(() => photo = file);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  (needsProof(status) && (photo == null || note.isEmpty)) ||
                      (note.isEmpty &&
                          photo == null &&
                          severity == issue.severity &&
                          !confirmSeverity)
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      await submit(
        {
          'status': status,
          'note': note,
          if (team.isNotEmpty) 'team': team,
          // Sending severity marks it officer-verified, so only send it when
          // the officer changed or explicitly confirmed it.
          if (severity != issue.severity || confirmSeverity)
            'severity': severity.key,
        },
        officer: true,
        photo: photo,
      );
    }
  }

  bool get isStaff => widget.role == 'officer' || widget.role == 'moderator';

  bool get isClosed =>
      issue.status == IssueStatus.resolved ||
      issue.status == IssueStatus.unconfirmed;

  /// Moving to resolved needs photo proof, except for notices.
  bool needsProof(String status) =>
      status == 'resolved' &&
      issue.status != IssueStatus.resolved &&
      issue.category != IssueCategory.notice;

  /// Lets the officer take a new photo or pick one from the gallery.
  Future<XFile?> choosePhoto(BuildContext ctx) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: ctx,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;
    try {
      return await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 82,
      );
    } catch (_) {
      if (ctx.mounted) _error(ctx, 'Photo unavailable');
      return null;
    }
  }

  /// Marks the case In Progress. For a reopened case this is "accept and
  /// restart work", and followers are told work has restarted.
  Future<void> startWork({required bool reopened}) async {
    final i = issue;
    var team = i.team ?? '';
    var note = reopened
        ? 'Reopened case accepted. Work restarted.'
        : 'Work started on site.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          reopened ? 'Accept reopened ${i.code}?' : 'Start work on ${i.code}?',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                reopened
                    ? 'The case moves to In Progress and followers are told that work has restarted.'
                    : 'The case moves to In Progress and followers are notified.',
              ),
              TextFormField(
                initialValue: team,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Assigned team'),
                onChanged: (v) => team = v.trim(),
              ),
              TextFormField(
                initialValue: note,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Note'),
                onChanged: (v) => note = v.trim(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(reopened ? 'Accept and restart work' : 'Mark in progress'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await submit({
        'status': 'in_progress',
        'note': note.isEmpty ? 'Work started.' : note,
        if (team.isNotEmpty) 'team': team,
      }, officer: true);
    }
  }

  /// Resolves the case with an after-repair photo and a note. The backend
  /// rejects a resolution without both, and alerts followers.
  Future<void> resolveWithProof() async {
    final i = issue;
    final photoRequired = i.category != IssueCategory.notice;
    var note = '';
    var team = i.team ?? '';
    XFile? photo;
    Future<Uint8List>? preview;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          Widget frame(String label, Widget? child) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    color: const Color(0xfff2efff),
                    child:
                        child ??
                        const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: _muted,
                          ),
                        ),
                  ),
                ),
              ),
            ],
          );
          return AlertDialog(
            title: Text('Resolve ${i.code}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    photoRequired
                        ? 'Add a photo taken after the repair and describe what was done. Followers are notified.'
                        : 'Describe how this notice was resolved. Followers are notified.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: frame(
                          'Before',
                          i.imageUrl == null ? null : picture(i.imageUrl!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: frame(
                          'After',
                          preview == null
                              ? null
                              : FutureBuilder<Uint8List>(
                                  future: preview,
                                  builder: (_, snap) => snap.hasData
                                      ? Image.memory(
                                          snap.data!,
                                          fit: BoxFit.cover,
                                        )
                                      : const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      photo == null ? 'Add after photo' : 'Replace after photo',
                    ),
                    onPressed: () async {
                      final file = await choosePhoto(ctx);
                      if (file != null && ctx.mounted) {
                        refresh(() {
                          photo = file;
                          preview = file.readAsBytes();
                        });
                      }
                    },
                  ),
                  TextFormField(
                    maxLength: 500,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Resolution note',
                      hintText: 'What was repaired or cleaned?',
                    ),
                    onChanged: (v) => refresh(() => note = v.trim()),
                  ),
                  TextFormField(
                    initialValue: team,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Team',
                    ),
                    onChanged: (v) => team = v.trim(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: note.isEmpty || (photoRequired && photo == null)
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Mark as resolved'),
              ),
            ],
          );
        },
      ),
    );
    if (ok == true && mounted) {
      await submit(
        {
          'status': 'resolved',
          'note': note,
          if (team.isNotEmpty) 'team': team,
        },
        officer: true,
        photo: photo,
      );
    }
  }

  Future<void> openVideo(String url) async {
    try {
      if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}
    if (mounted) _error(context, 'Video unavailable.');
  }

  /// Shows the citizen's newest reopen evidence and, for officers, the
  /// button to accept the case and restart work.
  Widget reopenPanel() {
    final r = issue.lastReopen!;
    final limit = issue.voting?['reopenLimit'] ?? 3;
    final evidence = r.evidenceUrl;
    return panel([
      heading(
        Icons.replay,
        'Reopened case',
        trailing: badge(
          '${issue.reopens} of $limit',
          Colors.red.shade700,
          Icons.replay,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        r.timeLabel.isEmpty
            ? 'A citizen reopened this incident with new evidence.'
            : 'A citizen reopened this incident on ${r.timeLabel}.',
        style: const TextStyle(color: _muted, fontSize: 13),
      ),
      if (r.note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '"${r.note}"',
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ),
      if (evidence != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: r.isVideo
              ? OutlinedButton.icon(
                  onPressed: () => openVideo(evidence),
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Play video evidence'),
                )
              : InkWell(
                  onTap: () => gallery([evidence]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(height: 170, child: picture(evidence)),
                  ),
                ),
        ),
      if (issue.resolutions.isNotEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'The earlier resolution and its photos are shown below.',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ),
      if (isStaff) ...[
        const SizedBox(height: 10),
        if (issue.status == IssueStatus.inProgress)
          const Row(
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: _purple),
              SizedBox(width: 6),
              Expanded(child: Text('Accepted. Work is in progress.')),
            ],
          )
        else
          FilledButton.icon(
            onPressed: busy ? null : () => startWork(reopened: true),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Accept and restart work'),
          ),
      ],
    ]);
  }

  /// Before photo (the report) next to the latest after-repair photo, plus
  /// earlier resolutions from before the case was reopened.
  Widget resolutionPanel() {
    final latest = issue.resolutions.first;
    final current = issue.status == IssueStatus.resolved;
    final pair = [?issue.imageUrl, ?latest.imageUrl];
    Widget shot(String label, String? url) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(height: 4),
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: url == null
                ? Container(
                    color: const Color(0xfff2efff),
                    alignment: Alignment.center,
                    child: const Text(
                      'No photo',
                      style: TextStyle(color: _muted),
                    ),
                  )
                : InkWell(
                    onTap: () => gallery(pair, pair.indexOf(url)),
                    child: picture(url),
                  ),
          ),
        ),
      ],
    );
    return panel([
      heading(
        Icons.compare_outlined,
        current ? 'Before and after' : 'Previous resolution',
      ),
      if (!current)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'This resolution was challenged and the case was reopened.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: shot('Before', issue.imageUrl)),
          const SizedBox(width: 10),
          Expanded(child: shot('After', latest.imageUrl)),
        ],
      ),
      if (latest.note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(latest.note),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          [
            ?latest.team,
            if (latest.timeLabel.isNotEmpty) 'Resolved ${latest.timeLabel}',
          ].join(' · '),
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ),
      if (issue.resolutions.length > 1) ...[
        const Divider(height: 24),
        const Text(
          'Earlier resolutions',
          style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
        ),
        for (final r in issue.resolutions.skip(1))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: r.imageUrl == null
                        ? const ColoredBox(
                            color: Color(0xfff2efff),
                            child: Icon(Icons.task_alt, color: _muted),
                          )
                        : InkWell(
                            onTap: () => gallery([r.imageUrl!]),
                            child: picture(r.imageUrl!),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.note.isEmpty ? 'Resolved' : r.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [?r.team, r.timeLabel]
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ]);
  }

  void redraw(VoidCallback change) => setState(change);
  final message = TextEditingController();
  Map<String, dynamic>? data;
  bool failed = false, posting = false;
  String sort = 'newest';
  int page = 1, request = 0;
  XFile? attachment;
  ExploreIssue get issue => widget.issue;
  ExploreRepo get repo => context.read<ExploreCubit>().repository;

  Future<void> loadCommunity({bool more = false}) async {
    final version = ++request;
    final next = more ? page + 1 : 1;
    try {
      final payload = await repo.community(issue.id, sort, next);
      if (!mounted || request != version) return;
      if (more) {
        payload['comments'] = [...data!['comments'], ...payload['comments']];
      }
      setState(() {
        data = payload;
        failed = false;
        page = next;
      });
    } catch (_) {
      if (mounted && version == request) setState(() => failed = true);
    }
  }

  Future<void> reload() async {
    try {
      await Future.wait([
        loadCommunity(),
        context.read<ExploreCubit>().refreshVote(issue.id),
      ]);
    } catch (_) {
      if (mounted) _error(context, 'Unable to refresh the incident.');
    }
  }

  Future<void> save(Future<void> Function() run) async {
    if (posting) return;
    setState(() => posting = true);
    try {
      await run();
    } catch (e) {
      if (mounted) {
        _error(
          context,
          e is ApiException ? e.message : 'Could not save. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => posting = false);
    }
  }

  Future<XFile?> pickPhoto() async {
    try {
      return await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 82,
      );
    } catch (_) {
      if (mounted) _error(context, 'Unable to open photos.');
      return null;
    }
  }

  Future<void> send(String text, XFile? file, {bool update = false}) async {
    if (text.trim().isEmpty && file == null) return;
    await save(() async {
      final api = repo;
      final id = issue.id;
      final url = file == null
          ? null
          : await AuthSession.client().uploadPhoto(
              await file.readAsBytes(),
              file.name,
            );
      if (!mounted) return;
      await api.addEntry(id, text.trim(), url, update: update);
      if (!mounted) return;
      if (update) {
        await reload();
      } else {
        message.clear();
        setState(() {
          attachment = null;
          sort = 'newest';
        });
        await loadCommunity();
      }
    });
  }

  Future<void> addUpdate() async {
    String note = '';
    XFile? file;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: const Text('Add an update'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Share a new observation in the incident history. This does not cast a vote.',
                ),
                TextField(
                  maxLength: 500,
                  maxLines: 3,
                  onChanged: (v) => change(() => note = v.trim()),
                  decoration: const InputDecoration(hintText: 'What changed?'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await pickPhoto();
                    if (picked != null && ctx.mounted) {
                      change(() => file = picked);
                    }
                  },
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(file?.name ?? 'Attach a photo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: note.isEmpty && file == null
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Post update'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) await send(note, file, update: true);
  }

  String get mapLink =>
      'https://www.google.com/maps/dir/?api=1&destination=${issue.latitude},${issue.longitude}';
  Future<void> directions() async {
    try {
      if (await launchUrl(
        Uri.parse(mapLink),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) _error(context, 'Unable to open Maps.');
  }

  Future<void> share() async {
    final text = '${issue.code} · ${issue.title}\n${issue.address}\n$mapLink';
    try {
      final box = context.findRenderObject() as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) _error(context, 'Incident copied.');
    }
  }

  List<String> get photos => {
    if (issue.imageUrl != null) issue.imageUrl!,
    for (final h in issue.history)
      if (h.evidence != null && !h.evidence!.endsWith('.mp4')) h.evidence!,
  }.toList();
  Widget picture(String url, {BoxFit fit = BoxFit.cover}) => Image.network(
    url,
    fit: fit,
    errorBuilder: (_, _, _) =>
        const Center(child: Icon(Icons.broken_image_outlined, color: _muted)),
  );
  void gallery(List<String> images, [int initial = 0]) {
    final controller = PageController(initialPage: initial);
    var index = initial;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    CloseButton(
                      color: Colors.white,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    Text(
                      '${index + 1} / ${images.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: controller,
                    itemCount: images.length,
                    onPageChanged: (i) => change(() => index = i),
                    itemBuilder: (_, i) => InteractiveViewer(
                      child: Center(
                        child: picture(images[i], fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  Widget panel(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0c352965),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Widget heading(IconData icon, String text, {Widget? trailing}) => Row(
    children: [
      Icon(icon, color: _purple, size: 22),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ),
      ?trailing,
    ],
  );
  Widget badge(String text, Color color, IconData icon) => Container(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget summary() {
    final i = issue;
    final cubit = context.read<ExploreCubit>();
    final images = photos;
    final meta = Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [
        badge(i.status.label, i.status.textColor, Icons.circle),
        badge(
          '${i.severityLabel} severity',
          i.severity.textColor,
          Icons.local_fire_department_outlined,
        ),
        badge(i.credibility.label, _muted, i.credibility.icon),
      ],
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          i.title,
          style: const TextStyle(
            fontSize: 19,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: directions,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: _purple),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  [
                    if (i.address.isNotEmpty) i.address,
                    if (i.distanceMeters > 0) i.formattedDistance(),
                  ].join(' · '),
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Reported ${i.formattedReportedTime()} · Anonymous',
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    );
    return panel([
      LayoutBuilder(
        builder: (_, bounds) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: images.isEmpty ? null : () => gallery(images),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  color: const Color(0xfff2efff),
                  width: bounds.maxWidth * .29,
                  height: bounds.maxWidth > 510 ? 142 : 108,
                  child: images.isEmpty
                      ? Icon(i.category.icon, size: 38, color: _purple)
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            picture(images.first),
                            Positioned(
                              bottom: 6,
                              right: 5,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '1/${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: copy),
          ],
        ),
      ),
      const SizedBox(height: 10),
      meta,
      if (i.description.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(i.description),
        ),
      if (i.dangerToLife)
        const Text(
          'Potential danger to life',
          style: TextStyle(color: Colors.red),
        ),
      if (i.team != null) Text('Assigned to ${i.team}'),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (_, bounds) {
          Widget action(
            String text,
            IconData icon,
            VoidCallback onTap, {
            bool primary = false,
            bool selected = false,
          }) => Expanded(
            child: Material(
              color: primary
                  ? _purple
                  : selected
                  ? const Color(0xffede8ff)
                  : Colors.white,
              shape: StadiumBorder(
                side: BorderSide(color: primary ? _purple : _line),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTap,
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 17,
                          color: primary ? Colors.white : _purple,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          text,
                          style: TextStyle(
                            color: primary ? Colors.white : _ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          final follow = action(
            i.isSaved ? 'Following' : 'Follow',
            i.isSaved ? Icons.notifications_active : Icons.notifications_none,
            () => cubit.toggleBookmark(i.id),
            selected: i.isSaved,
          );
          final support = action(
            'Support (${i.supporterCount})',
            i.isSupported ? Icons.thumb_up : Icons.thumb_up_outlined,
            () => cubit.toggleSupport(i.id),
            selected: i.isSupported,
          );
          final update = action(
            'Add Update',
            Icons.add_a_photo_outlined,
            addUpdate,
            primary: true,
          );
          return Row(
            children: [
              follow,
              const SizedBox(width: 5),
              support,
              const SizedBox(width: 5),
              update,
            ],
          );
        },
      ),
      if (isStaff)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : edit,
                icon: const Icon(Icons.edit_note),
                label: const Text('Update case'),
              ),
              // A reopened case is accepted from the Reopened case panel.
              if (!i.isActiveReopen &&
                  (i.status == IssueStatus.open ||
                      i.status == IssueStatus.disputed))
                OutlinedButton.icon(
                  onPressed: busy ? null : () => startWork(reopened: false),
                  icon: const Icon(Icons.engineering_outlined),
                  label: const Text('Mark in progress'),
                ),
              if (!isClosed)
                FilledButton.icon(
                  onPressed: busy ? null : resolveWithProof,
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Resolve with photo proof'),
                ),
            ],
          ),
        ),
    ]);
  }

  Widget history() => panel([
    heading(Icons.history, 'Incident History'),
    if (issue.history.isEmpty)
      const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text('No updates yet.', style: TextStyle(color: _muted)),
      ),
    for (final h in issue.history)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 10),
              child: Icon(
                Icons.circle,
                size: 11,
                color: h.isCurrent ? _purple : Colors.blueGrey.shade200,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    children: [
                      Text(
                        h.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        h.timeLabel,
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                  if (h.description.isNotEmpty)
                    Text(
                      h.description,
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  if (h.evidence != null)
                    TextButton.icon(
                      onPressed: () async {
                        if (h.evidence!.endsWith('.mp4')) {
                          if (!await launchUrl(
                                Uri.parse(h.evidence!),
                                mode: LaunchMode.externalApplication,
                              ) &&
                              mounted) {
                            _error(context, 'Video unavailable.');
                          }
                        } else {
                          gallery(photos, photos.indexOf(h.evidence!));
                        }
                      },
                      icon: const Icon(Icons.attachment),
                      label: const Text('View evidence'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfff8f8fd),
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        '${issue.category.label} · ${issue.code}',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      titleSpacing: 0,
      actions: [
        IconButton(
          tooltip: issue.isSaved ? 'Unfollow' : 'Follow',
          icon: Icon(issue.isSaved ? Icons.bookmark : Icons.bookmark_border),
          onPressed: () =>
              context.read<ExploreCubit>().toggleBookmark(issue.id),
        ),
        IconButton(
          tooltip: 'Share incident',
          icon: const Icon(Icons.share_outlined),
          onPressed: share,
        ),
        PopupMenuButton<String>(
          onSelected: (s) => s == 'map' ? directions() : reload(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'map', child: Text('Google Maps directions')),
            PopupMenuItem(value: 'reload', child: Text('Refresh')),
          ],
        ),
      ],
    ),
    bottomNavigationBar: composer(),
    body: SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        onRefresh: reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  summary(),
                  if (issue.isActiveReopen && issue.lastReopen != null)
                    reopenPanel(),
                  if (issue.resolutions.isNotEmpty) resolutionPanel(),
                  if (issue.category != IssueCategory.notice) votePanel(),
                  impactPanel(),
                  history(),
                  commentsPanel(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
