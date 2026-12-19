import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_card.dart';
import 'package:civic_connect/screens/auth/explore/widgets/issue_severity_badge.dart';

/// Opens the detailed civic issue bottom sheet matching the reference prototype
/// (`Category · Code`, bookmark button, address & distance, thumbnail, status,
/// description, support/bookmark actions, and Issue history timeline).
Future<void> showExploreIssueDetailSheet({
  required BuildContext context,
  required ExploreCubit cubit,
  required String issueId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _ExploreIssueDetailSheet(issueId: issueId),
    ),
  );
}

class _ExploreIssueDetailSheet extends StatelessWidget {
  final String issueId;

  const _ExploreIssueDetailSheet({required this.issueId});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: BlocConsumer<ExploreCubit, ExploreState>(
          listener: (context, state) {
            if (state.status == ExploreLoadStatus.failure) {
              _error(context, state.errorMessage ?? 'Sync failed');
            }
          },
          builder: (context, state) {
            final issue = state.allIssues
                .where((item) => item.id == issueId)
                .firstOrNull;
            if (issue == null) {
              return const SizedBox.shrink();
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 10.h, 8.w, 6.h),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.arrow_back,
                          size: 22.r,
                          color: ResColors.ink,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${issue.category.label} · ${issue.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ResTextStyles.caption.copyWith(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => context
                            .read<ExploreCubit>()
                            .toggleBookmark(issue.id),
                        icon: Icon(
                          issue.isSaved
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          size: 22.r,
                          color: issue.isSaved
                              ? ResColors.primary
                              : ResColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1.h, color: ResColors.line),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          issue.title,
                          style: ResTextStyles.h1.copyWith(fontSize: 21.sp),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16.r,
                              color: ResColors.slate,
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                state.selectedLocation == null
                                    ? issue.address
                                    : '${issue.address} · ${issue.formattedDistance()}',
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 13.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExploreIssueThumbnail(issue: issue, size: 96.r),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: issue.status.backgroundColor,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6.r,
                                          height: 6.r,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: issue.status.accentColor,
                                          ),
                                        ),
                                        SizedBox(width: 6.w),
                                        Text(
                                          issue.status.label,
                                          style: ResTextStyles.caption.copyWith(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w600,
                                            color: issue.status.textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    issue.description,
                                    style: ResTextStyles.body.copyWith(
                                      fontSize: 13.5.sp,
                                      color: ResColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    '${issue.formattedReportedTime()} · Anonymous report',
                                    style: ResTextStyles.caption.copyWith(
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionPill(
                                icon: issue.isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                label: issue.isSaved ? 'Following' : 'Follow',
                                active: issue.isSaved,
                                onTap: () => context
                                    .read<ExploreCubit>()
                                    .toggleBookmark(issue.id),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: _buildActionPill(
                                icon: issue.isSupported
                                    ? Icons.thumb_up
                                    : Icons.thumb_up_outlined,
                                label: 'Support (${issue.supporterCount})',
                                active: issue.isSupported,
                                onTap: () => context
                                    .read<ExploreCubit>()
                                    .toggleSupport(issue.id),
                              ),
                            ),
                          ],
                        ),
                        _Verification(issue),
                        for (final entry in issue.history)
                          if (entry.evidence != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${entry.title} · ${entry.timeLabel}'),
                                if (entry.evidence!.endsWith('.mp4'))
                                  TextButton.icon(
                                    onPressed: () async {
                                      final uri = Uri.parse(entry.evidence!);
                                      if (!await launchUrl(
                                            uri,
                                            mode:
                                                LaunchMode.externalApplication,
                                          ) &&
                                          context.mounted) {
                                        _error(context, 'Could not open video');
                                      }
                                    },
                                    icon: const Icon(Icons.play_circle_outline),
                                    label: const Text('View video'),
                                  )
                                else
                                  Image.network(
                                    entry.evidence!,
                                    height: 160,
                                    errorBuilder: (_, _, _) =>
                                        const Text('Photo unavailable'),
                                  ),
                              ],
                            ),
                        if (issue.history.isNotEmpty) ...[
                          SizedBox(height: 22.h),
                          Text(
                            'Issue history',
                            style: ResTextStyles.h3.copyWith(fontSize: 16.sp),
                          ),
                          SizedBox(height: 12.h),
                          ...issue.history.map(_buildHistoryRow),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: active ? ResColors.primarySoft : ResColors.fieldBg,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: active
                ? ResColors.primary.withValues(alpha: 0.3)
                : ResColors.line,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17.r,
              color: active ? ResColors.primary : ResColors.ink,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ResTextStyles.button.copyWith(
                  fontSize: 13.sp,
                  color: active ? ResColors.primary : ResColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryRow(IssueHistoryEntry entry) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 5.h),
            child: Container(
              width: 8.r,
              height: 8.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: entry.isCurrent
                    ? ResColors.primary
                    : ResColors.inputBorder,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.title,
                        style: ResTextStyles.fieldLabel.copyWith(
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ),
                    Text(
                      entry.timeLabel,
                      style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  entry.description,
                  style: ResTextStyles.caption.copyWith(fontSize: 12.5.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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

class _Verification extends StatefulWidget {
  final ExploreIssue issue;
  const _Verification(this.issue);
  @override
  State<_Verification> createState() => _VerificationState();
}

class _VerificationState extends State<_Verification> {
  Timer? timer;
  bool refreshing = false;
  @override
  void initState() {
    super.initState();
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

  Widget votingPanel(ExploreIssue issue, String? role) {
    final v = issue.voting!;
    final requiredVotes = v['required'] as int;
    final end = DateTime.tryParse(v['endsAt'] ?? '')?.toLocal();
    final next = DateTime.tryParse(v['reopenAt'] ?? '')?.toLocal();
    final left = end?.difference(DateTime.now());
    final limit = v['reopens'] >= v['reopenLimit'];
    final open = v['result'] == null && left != null && left.inSeconds > 0;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(switch (v['result']) {
              'verified' => 'Community verified',
              'disputed' => 'Disputed',
              'unconfirmed' => 'Unconfirmed',
              'superseded' => issue.status.label,
              null when next != null => issue.status.label,
              _ => open ? 'Community voting' : 'Voting closed',
            }, style: Theme.of(context).textTheme.titleMedium),
            Text("${v['activeUsers']} eligible residents within 500 m"),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (issue.confirmedCount / requiredVotes).clamp(0.0, 1.0),
            ),
            Text(
              "${issue.confirmedCount} of $requiredVotes confirmations needed (${v['percent']}%)",
            ),
            if (open) ...[
              Text(
                '48-hour vote · ${left.inHours}h ${left.inMinutes % 60}m left',
              ),
              if (!v['eligible'] && !issue.isMine)
                const Text(
                  'Only residents with a nearby point saved in Alert settings when voting started can vote.',
                ),
            ],
            if (next != null) ...[
              Text("Reopened ${v['reopens']} of ${v['reopenLimit']} times"),
              if (limit)
                const Text('Reopening limit reached.')
              else if (next.isAfter(DateTime.now()))
                Text('Can reopen from ${next.toString().substring(0, 16)}')
              else if (role == 'citizen')
                OutlinedButton.icon(
                  onPressed: busy ? null : reopen,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reopen incident'),
                ),
            ],
          ],
        ),
      ),
    );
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
                  onChanged: (v) => status = v!,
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
                TextButton.icon(
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    photo == null ? 'Attach evidence' : 'Replace evidence',
                  ),
                  onPressed: () async {
                    try {
                      final file = await ImagePicker().pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1600,
                        imageQuality: 80,
                      );
                      if (file != null && ctx.mounted) {
                        refresh(() => photo = file);
                      }
                    } catch (_) {
                      if (ctx.mounted) _error(ctx, 'Photo unavailable');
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
                  note.isEmpty &&
                      photo == null &&
                      severity == issue.severity &&
                      !confirmSeverity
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

  @override
  Widget build(BuildContext context) {
    final i = widget.issue;
    final repair = i.status == IssueStatus.repairSubmitted;
    final v = i.voting;
    final allowed =
        repair ||
        (v == null
            ? i.status != IssueStatus.unconfirmed
            : v['eligible'] == true &&
                  v['result'] == null &&
                  (DateTime.tryParse(
                        v['endsAt'] ?? '',
                      )?.isAfter(DateTime.now()) ??
                      false));
    final role = context.read<AuthSessionCubit?>()?.state.user?.role;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6.w,
          runSpacing: 6.h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IssueSeverityBadge(issue: i, showSuffix: true),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(i.credibility.icon, size: 14.r, color: ResColors.slate),
                SizedBox(width: 4.w),
                Text(
                  i.credibility.label,
                  style: ResTextStyles.caption.copyWith(
                    color: ResColors.slate,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ],
        ),
        if (i.dangerToLife)
          Padding(
            padding: EdgeInsets.only(top: 4.h),
            child: Text(
              'Reporter says someone may be in danger',
              style: ResTextStyles.caption.copyWith(
                color: ResColors.severityCriticalText,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        SizedBox(height: 8.h),
        if (i.team != null) Text('Assigned to ${i.team}'),
        if (role == 'officer' || role == 'moderator')
          OutlinedButton(
            onPressed: busy ? null : edit,
            child: const Text('Update case'),
          ),
        if (i.category != IssueCategory.notice) ...[
          if (i.needsReview)
            Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: ResColors.statusInProgressBg,
                borderRadius: BorderRadius.circular(ResFonts.radiusSmall.r),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 18.r,
                    color: ResColors.statusInProgressText,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'Flagged for officer review: residents say this issue '
                      'is not there.',
                      style: ResTextStyles.caption.copyWith(
                        color: ResColors.statusInProgressText,
                        fontSize: 13.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (v != null)
            votingPanel(i, role)
          else
            Text('${i.confirmedCount} residents confirmed this issue'),
          if (!repair && i.absentCount > 0)
            Text(
              i.absentCount == 1
                  ? '1 resident says it is not there'
                  : '${i.absentCount} residents say it is not there',
              style: ResTextStyles.caption.copyWith(
                color: ResColors.slate,
                fontSize: 13.sp,
              ),
            ),
          if (allowed &&
              !i.isMine &&
              ![
                IssueStatus.resolved,
                IssueStatus.disputed,
              ].contains(i.status)) ...[
            Text(
              repair ? 'Has this been fixed?' : 'Have you seen this issue?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final v
                    in (repair
                            ? {
                                'fixed': 'Fixed',
                                'still_there': 'Still there',
                                'unsure': 'Unsure',
                              }
                            : {
                                'present': 'Present',
                                'absent': 'Absent',
                                'unsure': 'Unsure',
                              })
                        .entries)
                  ChoiceChip(
                    label: Text(v.value),
                    selected: i.observation == v.key,
                    onSelected: busy
                        ? null
                        : (_) => submit({'answer': v.key, 'round': i.round}),
                  ),
              ],
            ),
          ],
        ],
        if (busy) const LinearProgressIndicator(),
      ],
    );
  }
}
