part of 'main.dart';

const _interruptions = {
  '': 'None',
  'meeting': 'Meeting',
  'message': 'Message',
  'contextSwitch': 'Context switch',
  'fatigue': 'Fatigue',
  'other': 'Other',
};

extension Review on Lake {
  Widget monthly() {
    final start = DateTime(nowLocal.year, nowLocal.month - monthOffset);
    final end = monthOffset == 0
        ? nowLocal
        : DateTime(start.year, start.month + 1, 0);
    final prev = DateTime(start.year, start.month - 1);
    final first = day(start), last = day(end);
    final compareDays = min(end.day, DateTime(start.year, start.month, 0).day);
    final prevStart = day(prev),
        prevEnd = day(offset(prev, compareDays - 1)),
        compareEnd = day(offset(start, compareDays - 1));
    final hours = List<int>.filled(12, 0),
        weekdays = List<int>.filled(7, 0),
        interruptHours = List<int>.filled(12, 0);
    final totals = <String, int>{}, tags = <String, int>{};
    int total = 0,
        prior = 0,
        comparable = 0,
        finished = 0,
        logged = 0,
        interrupted = 0,
        reflected = 0;
    for (final s in db.history) {
      final String key = s['dateKey'];
      final m = (s['durationMinutes'] as num).round();
      if (key.compareTo(prevStart) >= 0 && key.compareTo(prevEnd) <= 0)
        prior += m;
      if (key.compareTo(first) < 0 || key.compareTo(last) > 0) continue;
      final started = DateTime.parse(s['startedAt']).toLocal();
      final bucket = started.hour ~/ 2;
      hours[bucket] += m;
      weekdays[(DateTime.tryParse(key) ?? started).weekday - 1] += m;
      totals[key] = (totals[key] ?? 0) + m;
      total += m;
      if (key.compareTo(compareEnd) <= 0) comparable += m;
      logged++;
      if (s['status'] == 'completed') finished++;
      final tag = (s['interruptionTag'] ?? '').toString();
      if (s['focusRating'] != null || s.containsKey('interruptionTag'))
        reflected++;
      if (tag.isNotEmpty) {
        final label = _interruptions[tag] ?? 'Other';
        tags[label] = (tags[label] ?? 0) + 1;
        interruptHours[bucket]++;
        interrupted++;
      }
    }
    final name = DateFormat('MMMM yyyy').format(start);
    final ranked = tags.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final best = totals.entries.toList()
      ..sort(
        (a, b) => b.value == a.value
            ? a.key.compareTo(b.key)
            : b.value.compareTo(a.value),
      );
    final delta = comparable - prior;
    final change =
        '${delta == 0 ? 'Same focus time' : "${mins(delta.abs())} ${delta > 0 ? 'more' : 'less'} focus"} for days 1–$compareDays compared with ${DateFormat('MMMM').format(prev)}.';
    int peak(List<int> v) => v.indexOf(v.reduce(max));
    String window(int n) => '${_hm(n * 120)}–${_hm(n * 120 + 120)}';
    final strongest = peak(weekdays);
    final weekday = DateFormat('EEEE').format(DateTime(2024, 1, 1 + strongest));
    final goals = totals.values
        .where((v) => v >= cfg['dailyGoalMinutes'])
        .length;
    final high = peak(hours);
    final dayLabel = best.isEmpty
        ? '—'
        : DateFormat('EEE, MMM d').format(DateTime.parse(best.first.key));
    final patterns = interrupted == 0
        ? 'No interruptions tagged. Add one in a session’s reflection or history.'
        : '${ranked.first.key} was the most reported distraction. The most interrupted sessions started at ${window(peak(interruptHours))}.';
    void save() {
      export(
        [
          '# Cadence · $name',
          '',
          '$first – $last · All projects',
          '${mins(total)} of focus · $finished of $logged sessions completed',
          '${totals.length} active days · Daily goal met $goals times',
          change,
          if (logged > 0) ...[
            '',
            '## Focus patterns',
            'Peak start window · ${window(high)} · ${mins(hours[high])}',
            'Top weekday · $weekday · ${mins(weekdays[strongest])}',
            'Best day · $dayLabel · ${mins(best.first.value)}',
          ],
          '',
          '## Interruptions',
          '$interrupted tagged · $reflected reviewed · $logged sessions',
          patterns,
          for (final tag in ranked) '- ${tag.key} · ${tag.value}',
          '',
          '## Daily focus',
          for (final key in totals.keys.toList()..sort())
            '- $key · ${mins(totals[key]!)}',
        ].join('\n'),
        'md',
      );
    }

    return book([
      top('Monthly', [
        icon(Icons.ios_share_rounded, save, 'Save monthly report'),
      ]),
      inset(
        Row(
          children: [
            icon(Icons.chevron_left, () {
              monthOffset++;
              refresh();
            }, 'Previous month'),
            Expanded(
              child: tap(
                t(name, align: TextAlign.center, weight: 750, size: 21),
                () {
                  monthOffset = 0;
                  refresh();
                },
              ),
            ),
            icon(
              Icons.chevron_right,
              monthOffset > 0
                  ? () {
                      monthOffset--;
                      refresh();
                    }
                  : null,
              'Next month',
            ),
          ],
        ),
      ),
      block('All projects', [
        t(mins(total), size: 43, serif: true, weight: 760),
        t('$finished of $logged sessions completed', size: 16),
        gap(8),
        t(change, size: 15, lines: null, color: muted),
        gap(10),
        meter(goals, end.day),
        gap(6),
        t('Daily goal reached on $goals of ${end.day} days', size: 15),
      ]),
      if (logged == 0)
        inset(
          row(
            'No sessions this month',
            Icons.history_rounded,
            () => go(6),
            detail: 'Browse session history',
          ),
        )
      else ...[
        block('Focus patterns', [
          row('Peak hours', Icons.schedule_rounded, null, value: window(high)),
          SizedBox(
            height: 92 * u,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, m) in hours.indexed)
                  Expanded(
                    child: Tooltip(
                      message: '${window(i)} · ${mins(m)}',
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3 * u),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: glide,
                              height: (4 + 57 * m / max(1, hours[high])) * u,
                              decoration: BoxDecoration(
                                color: m == 0
                                    ? edge
                                    : i == high
                                    ? accent
                                    : muted,
                                borderRadius: BorderRadius.circular(6 * u),
                              ),
                            ),
                            gap(5),
                            t('${2 * i}', size: 12, weight: 650),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          t('Minutes grouped by local start time.', size: 14, color: muted),
          gap(8),
          line(),
          row(
            weekday,
            Icons.calendar_view_week_outlined,
            null,
            detail: 'Top weekday',
            value: mins(weekdays[strongest]),
          ),
          row(
            dayLabel,
            Icons.event_available_rounded,
            null,
            detail: 'Best day',
            value: mins(best.first.value),
          ),
        ]),
        block('Distractions', [
          t(
            '$interrupted tagged · $reflected of $logged sessions reviewed',
            size: 16,
            weight: 680,
            lines: null,
          ),
          gap(9),
          t(patterns, size: 16, lines: null),
          for (final e in ranked) ...[
            gap(12),
            Row(
              children: [
                Expanded(child: t(e.key, size: 16)),
                t('${e.value}', size: 16),
              ],
            ),
            gap(4),
            meter(e.value, interrupted),
          ],
          gap(10),
          row('Review sessions', Icons.history, () => go(6)),
        ]),
      ],
      inset(
        pill('Save monthly report', save, symbol: Icons.file_download_outlined),
      ),
      gap(14),
    ]);
  }
}
