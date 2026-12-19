part of 'explore_issue_detail_sheet.dart';

const _impact = [
  ('life', 'Risk to human life', Icons.health_and_safety_outlined),
  ('movement', 'Impact on public movement', Icons.directions_car_outlined),
  ('severity', 'Community severity assessment', Icons.groups_outlined),
  ('people', 'Number of people potentially affected', Icons.layers_outlined),
];

extension _Community on _IncidentPageState {
  Future<void> poll() async {
    final choices = Set<String>.from(data?['impact']?['mine'] ?? []);
    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: const Text('Community impact'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select all impacts you observed. Percentages show the share of respondents selecting each item. This poll does not change severity or incident status.',
                ),
                for (final a in _impact)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: _purple,
                    title: Text(a.$2),
                    value: choices.contains(a.$1),
                    onChanged: (v) => change(() {
                      if (v == true) {
                        choices.add(a.$1);
                      } else {
                        choices.remove(a.$1);
                      }
                    }),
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
              onPressed: choices.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Save response'),
            ),
          ],
        ),
      ),
    );
    if (submit == true && mounted) {
      await save(() async {
        await repo.rate(issue.id, choices);
        if (mounted) await loadCommunity();
      });
    }
  }

  Widget impactPanel() {
    final impact = data?['impact'];
    final n = impact?['responses'] ?? 0;
    return panel([
      heading(
        Icons.bar_chart_rounded,
        'Community Impact',
        trailing: Tooltip(
          message: 'Informational only. Does not change severity or voting.',
          child: const Icon(Icons.info_outline, color: _muted, size: 18),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Informational · $n responses',
        style: const TextStyle(color: _muted, fontSize: 12),
      ),
      for (final a in _impact)
        Builder(
          builder: (_) {
            final value = impact?['percentages']?[a.$1] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Icon(a.$3, size: 19, color: _purple),
                  const SizedBox(width: 7),
                  Expanded(
                    flex: 3,
                    child: Text(a.$2, style: const TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: LinearProgressIndicator(
                      value: value / 100,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(9),
                      color: _purple,
                      backgroundColor: _line,
                    ),
                  ),
                  SizedBox(
                    width: 42,
                    child: Text(
                      n == 0 ? '—' : '$value%',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      TextButton(
        onPressed: posting || impact == null ? null : poll,
        child: Text(
          impact?['mine']?.isNotEmpty == true
              ? 'Edit your assessment'
              : 'Assess impact',
        ),
      ),
    ]);
  }

  String age(String date) {
    final elapsed = DateTime.now().difference(DateTime.parse(date));
    if (elapsed.inDays > 0) return '${elapsed.inDays}d ago';
    if (elapsed.inHours > 0) return '${elapsed.inHours}h ago';
    if (elapsed.inMinutes > 0) return '${elapsed.inMinutes}m ago';
    return 'Just now';
  }

  Widget comment(Map<String, dynamic> c) {
    final String name = c['name'];
    final String? photo = c['imageUrl'];
    final uri = Uri.tryParse(photo ?? '');
    final image =
        uri?.scheme == 'http' &&
            uri?.host == Uri.parse(ApiConst.baseUrl).host &&
            ApiConst.baseUrl.startsWith('https:')
        ? uri!.replace(scheme: 'https').toString()
        : photo;
    return Column(
      children: [
        const Divider(color: _line),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xffeee9ff),
              child: Text(
                name.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: _purple,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        age(c['at']),
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                  if (c['text'] != '')
                    Text(c['text'], style: const TextStyle(fontSize: 14)),
                  if (image != null)
                    InkWell(
                      onTap: () => gallery([image]),
                      child: SizedBox(
                        height: 100,
                        width: 130,
                        child: picture(image),
                      ),
                    ),
                ],
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(42, 44),
                padding: const EdgeInsets.all(4),
                foregroundColor: _purple,
              ),
              onPressed: posting
                  ? null
                  : () => save(() async {
                      await repo.react(issue.id, c['id'], like: !c['liked']);
                      if (mounted) await loadCommunity();
                    }),
              icon: Icon(
                c['liked'] ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 17,
              ),
              label: Text("${c['likes']}"),
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 120),
              icon: const Icon(Icons.more_vert, size: 19),
              onSelected: (action) async {
                if (action == 'copy') {
                  await Clipboard.setData(ClipboardData(text: c['text']));
                  return;
                }
                if (action == 'photo') {
                  gallery([image!]);
                  return;
                }
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete your comment?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (ok == true && mounted) {
                  await save(() async {
                    await repo.react(issue.id, c['id']);
                    if (mounted) await loadCommunity();
                  });
                }
              },
              itemBuilder: (_) => [
                if (c['text'] != '')
                  const PopupMenuItem(value: 'copy', child: Text('Copy text')),
                if (image != null)
                  const PopupMenuItem(
                    value: 'photo',
                    child: Text('View photo'),
                  ),
                if (c['isMine'])
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget commentsPanel() => panel([
    heading(
      Icons.chat_bubble_outline,
      "Comments (${data?['total'] ?? 0})",
      trailing: DropdownButton<String>(
        value: sort,
        underline: const SizedBox(),
        style: const TextStyle(color: _ink, fontSize: 13),
        items: const [
          DropdownMenuItem(value: 'newest', child: Text('Newest')),
          DropdownMenuItem(value: 'oldest', child: Text('Oldest')),
        ],
        onChanged: (v) {
          if (v != null) {
            redraw(() => sort = v);
            unawaited(loadCommunity());
          }
        },
      ),
    ),
    if (failed)
      TextButton(
        onPressed: loadCommunity,
        child: const Text('Discussion unavailable · Retry'),
      )
    else if (data == null)
      const LinearProgressIndicator()
    else if (data!['total'] == 0)
      const Text('Be the first to comment.', style: TextStyle(color: _muted)),
    for (final c in data?['comments'] ?? []) comment(c),
    if (data?['hasMore'] == true)
      TextButton(
        onPressed: () => loadCommunity(more: true),
        child: const Text('Load more'),
      ),
  ]);

  Widget composer() => Material(
    color: Colors.white,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          8 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (attachment != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      attachment!.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: posting
                        ? null
                        : () => redraw(() => attachment = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: message,
                    enabled: !posting,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Write a comment…',
                      filled: true,
                      fillColor: const Color(0xfff6f6fc),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(26),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Attach photo',
                        onPressed: posting
                            ? null
                            : () async {
                                final picked = await pickPhoto();
                                if (mounted && picked != null) {
                                  redraw(() => attachment = picked);
                                }
                              },
                        icon: const Icon(Icons.image_outlined),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send comment',
                  style: IconButton.styleFrom(
                    backgroundColor: _purple,
                    minimumSize: const Size(46, 46),
                  ),
                  onPressed: posting
                      ? null
                      : () => send(message.text, attachment),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
