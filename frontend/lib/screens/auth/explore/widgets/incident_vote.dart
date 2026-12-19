part of 'explore_issue_detail_sheet.dart';

const _answers = [
  (
    'present',
    'I can confirm',
    'The incident exists at the reported location.',
    Icons.check_circle_outline,
    Color(0xff13813c),
  ),
  (
    'absent',
    'Incorrect report',
    'The reported information is incorrect.',
    Icons.cancel_outlined,
    Color(0xffc62835),
  ),
  (
    'resolved',
    'Already resolved',
    'The incident existed but has been fixed or cleaned.',
    Icons.task_alt,
    Color(0xff175bc4),
  ),
  (
    'unsure',
    'Unable to verify',
    'I cannot confirm the current situation.',
    Icons.info_outline,
    Color(0xff53576d),
  ),
];

extension _Voting on _IncidentPageState {
  Widget votePanel() {
    final v = issue.voting;
    final until = DateTime.tryParse(v?['endsAt'] ?? '');
    final remaining = until?.difference(DateTime.now());
    final next = DateTime.tryParse(v?['reopenAt'] ?? '')?.toLocal();
    final open =
        v != null &&
        v['result'] == null &&
        remaining != null &&
        remaining.inSeconds > 0 &&
        next == null;
    final canVote = open && !issue.isMine && v['eligible'] == true;
    final result = switch (v?['result']) {
      'verified' => 'Community Verified',
      'manual_review' => 'Manual Review',
      'resolution_review' => 'Resolution Review Required',
      'disputed' => 'Disputed',
      'unconfirmed' => 'Unconfirmed',
      'superseded' => issue.status.label,
      _ => open ? 'Community voting' : issue.status.label,
    };
    return panel([
      heading(
        Icons.groups_outlined,
        'Is this incident still present at this location?',
      ),
      const SizedBox(height: 7),
      if (v == null)
        const Text(
          'Voting details are unavailable on this server. Pull down to retry.',
          style: TextStyle(color: _muted),
        )
      else ...[
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            Text(
              "${v['total'] ?? 0} votes · ${v['radiusMeters'] ?? 500} m area",
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
            if (open)
              Text(
                '${remaining.inHours}h ${remaining.inMinutes % 60}m left',
                style: const TextStyle(
                  color: _purple,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        if (!open)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              result,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _purple,
              ),
            ),
          ),
        if (open && !canVote)
          Text(
            issue.isMine
                ? 'You cannot verify your own report.'
                : 'Only eligible residents with a nearby point saved at the start of this round can vote.',
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
        for (final a in _answers)
          Builder(
            builder: (_) {
              final selected = issue.observation == a.$1;
              return Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Semantics(
                  selected: selected,
                  button: true,
                  enabled: canVote && !busy,
                  child: Material(
                    color: selected
                        ? a.$5.withValues(alpha: .08)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: selected ? a.$5 : _line,
                        width: 1.2,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: canVote && !busy
                          ? () => submit({'answer': a.$1, 'round': issue.round})
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            Icon(a.$4, color: a.$5, size: 25),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.$2,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: _ink,
                                    ),
                                  ),
                                  Text(
                                    a.$3,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.3,
                                      color: _muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 5),
                            if (open)
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                color: selected
                                    ? a.$5
                                    : Colors.blueGrey.shade200,
                                size: 21,
                              )
                            else
                              Text(
                                "${v['counts']?[a.$1] ?? 0}",
                                style: TextStyle(
                                  color: a.$5,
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
            },
          ),
        if (busy) const LinearProgressIndicator(),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(
            "${v['percent']}% threshold · ${v['required']} required",
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          children: [
            Text(
              "${v['activeUsers']} eligible residents · 48-hour vote",
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
            for (final a in [
              ..._answers.map((a) => (a.$2, v['counts']?[a.$1] ?? 0, a.$5)),
              ('Not voted', v['notVoted'] ?? v['activeUsers'], _muted),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(a.$1, style: const TextStyle(fontSize: 12)),
                    ),
                    Expanded(
                      flex: 2,
                      child: LinearProgressIndicator(
                        value: v['activeUsers'] == 0
                            ? 0
                            : a.$2 / v['activeUsers'],
                        color: a.$3,
                        backgroundColor: _line,
                      ),
                    ),
                    SizedBox(
                      width: 75,
                      child: Text(
                        '${a.$2} (${v['activeUsers'] == 0 ? 0 : (100 * a.$2 / v['activeUsers']).round()}%)',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            const Text(
              'Unable to verify is neutral. Multiple qualifying options require manual review. A resolved vote requests an authority check.',
              style: TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
        if (next != null) ...[
          Text("Reopened ${v['reopens']} of ${v['reopenLimit']} times"),
          if (v['reopens'] >= v['reopenLimit'])
            const Text('Reopening limit reached.')
          else if (next.isAfter(DateTime.now()))
            Text('Can reopen from ${next.toString().substring(0, 16)}')
          else if (widget.role == 'citizen')
            OutlinedButton.icon(
              onPressed: busy ? null : reopen,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reopen incident'),
            ),
        ],
      ],
    ]);
  }
}
