part of 'main.dart';

extension Insights on Lake {
  Color projectColor(dynamic id) {
    final index = db.projects.indexWhere((p) => p['id'] == id);
    if (index >= 0) {
      final hex = db.projects[index]['color'];
      if (hex is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) {
        return Color(int.parse('ff${hex.substring(1)}', radix: 16));
      }
    }
    return [
      accent,
      night ? const Color(0xff9dc6ac) : const Color(0xff51745c),
      Colors.amber.shade700,
      Colors.blue,
      Colors.purple,
    ][(index < 0 ? db.projects.length : index) % 5];
  }

  Widget analytics() {
    final today = DateTime.now(),
        dates = List.generate(
          days,
          (i) => offset(DateTime.now(), i - days + 1),
        );
    final start = day(dates.first), end = day(today);
    final ss = db.history
        .where(
          (s) =>
              (statsProject.isEmpty || s['projectId'] == statsProject) &&
              s['dateKey'].compareTo(start) >= 0 &&
              s['dateKey'].compareTo(end) <= 0,
        )
        .toList();
    final total = minutes(ss);
    final sums = <String, int>{}, groups = <String, int>{};
    for (final s in ss) {
      final int m = s['durationMinutes'].round();
      sums[s['dateKey']] = (sums[s['dateKey']] ?? 0) + m;
      final key = db.project(s['projectId']);
      groups[key] = (groups[key] ?? 0) + m;
    }
    final breakdown = groups.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final values = dates.map((d) => sums[day(d)] ?? 0).toList();
    final peak = values.reduce(max),
        step = peak == 0
            ? 60
            : [5, 10, 15, 30, 60, 120, 180, 240, 360].firstWhere(
                (x) => x * 4 >= peak,
                orElse: () => ((peak / 240).ceil()) * 60,
              );
    final selected = bar ?? values.indexOf(peak);
    final chartH = min(h * .201, 162 * u);
    final labelEvery = days == 7 ? 1 : days ~/ 6;
    return book([
      top('Analytics', [
        icon(Icons.insights_rounded, () => go(11), 'Weekly report'),
        icon(
          Icons.ios_share_outlined,
          () => exports(ss, days),
          'Share analytics',
        ),
      ]),
      inset(
        segments(['7 days', '30 days', '90 days'], [7, 30, 90].indexOf(days), (
          i,
        ) {
          days = [7, 30, 90][i];
          bar = null;
          refresh();
        }),
      ),
      inset(
        row(
          'Monthly insights',
          Icons.auto_graph_rounded,
          () => go(13),
          detail: 'Peak hours and interruptions',
        ),
      ),
      if (statsProject.isNotEmpty)
        TextButton(
          onPressed: () {
            statsProject = '';
            refresh();
          },
          child: t('${db.project(statsProject)} ×'),
        ),
      gap(8),
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            t(mins(total), serif: true, size: 67, weight: 690),
            t(
              'Focus time  ·  ${ss.length} ${ss.length == 1 ? 'session' : 'sessions'}',
              size: 19,
            ),
            gap(31),
            SizedBox(
              height: chartH + 25 * u,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (int i = 0; i < 5; i++) ...[
                    Positioned(
                      top: i * chartH / 4,
                      right: 0,
                      left: 32 * u,
                      child: line(),
                    ),
                    Positioned(
                      top: i * chartH / 4 - 10 * u,
                      left: -5 * u,
                      width: 32 * u,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: t(i == 4 ? '0' : mins(step * (4 - i)), size: 16),
                      ),
                    ),
                  ],
                  Positioned(
                    top: 0,
                    bottom: 25 * u,
                    left: 32 * u,
                    right: 0,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < days; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                bar = bar == i ? null : i;
                                refresh();
                              },
                              child: SizedBox.expand(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    widthFactor: .82,
                                    child: TweenAnimationBuilder<double>(
                                      key: ValueKey('$days-$i'),
                                      duration: Duration(
                                        milliseconds: 340 + i * 140 ~/ days,
                                      ),
                                      curve: ease,
                                      tween: Tween(
                                        begin: 0,
                                        end: chartH * values[i] / (4 * step),
                                      ),
                                      builder: (c, y, _) => Container(
                                        height: y,
                                        decoration: BoxDecoration(
                                          color: i == selected ? accent : muted,
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(7 * u),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: chartH + 4 * u,
                    left: 32 * u,
                    right: 0,
                    child: Row(
                      children: [
                        for (int i = 0; i < days; i += labelEvery)
                          Expanded(
                            child: t(
                              days == 7
                                  ? DateFormat('E').format(dates[i])[0]
                                  : DateFormat('MMM d').format(dates[i]),
                              size: days == 7 ? 16 : 12,
                              align: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (bar != null || ss.isEmpty)
                    Align(
                      alignment: Alignment.center,
                      child: tap(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: sheetColor,
                          ),
                          child: t(
                            bar == null
                                ? 'No sessions in this period'
                                : '${DateFormat("MMM d").format(dates[selected])} · ${mins(values[selected])}',
                            size: 15,
                          ),
                        ),
                        () {
                          bar = null;
                          refresh();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      art('peaks', 62 * u),
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            gap(7),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      t('Daily average'),
                      t(mins(total / days), size: 33, serif: true, weight: 660),
                    ],
                  ),
                ),
                Container(width: 1, height: 55 * u, color: edge),
                gap(25),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      t('Streak'),
                      t(
                        '${db.streak} ${db.streak == 1 ? 'day' : 'days'}',
                        size: 33,
                        serif: true,
                        weight: 660,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            gap(17),
            line(),
            gap(11),
            heading('By project'),
            gap(9),
            if (ss.isEmpty)
              row('Log a session', Icons.add, () => logSession(today)),
            for (final e in breakdown)
              SizedBox(
                height: 36 * u,
                child: Row(
                  children: [
                    dot(
                      projectColor(
                        ss.firstWhere(
                          (s) => db.project(s['projectId']) == e.key,
                        )['projectId'],
                      ),
                    ),
                    gap(10),
                    SizedBox(width: 78 * u, child: t(e.key)),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: e.value / max(1, total),
                        color: muted,
                        backgroundColor: edge,
                        minHeight: 9 * u,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    gap(12),
                    t(mins(e.value)),
                  ],
                ),
              ),
            gap(16 + max(0.0, h - nav - 732 * u) / u),
            line(),
            row(
              'Detailed reports',
              Icons.auto_graph,
              () {
                reports = !reports;
                refresh();
              },
              end: Icon(
                reports ? Icons.expand_less : Icons.expand_more,
                color: text,
              ),
            ),
            if (reports) report(ss, sums),
          ],
        ),
      ),
    ]);
  }

  Widget report(List<D> ss, Map<String, int> sums) {
    final hours = List<int>.filled(24, 0);
    final interruptions = <String, int>{};
    final scores = <num>[];
    for (final s in ss) {
      hours[DateTime.parse(s['startedAt']).toLocal().hour] +=
          (s['durationMinutes'] as num).round();
      if (s['focusRating'] is num) scores.add(s['focusRating']);
      final tag = s['interruptionTag'];
      if (tag is String && tag.isNotEmpty)
        interruptions[tag] = (interruptions[tag] ?? 0) + 1;
    }
    final best = hours.indexOf(hours.reduce(max));
    final byDay = <String, int>{};
    for (final s in db.history) {
      if (statsProject != '' && statsProject != s['projectId']) continue;
      byDay[s['dateKey']] =
          (byDay[s['dateKey']] ?? 0) + (s['durationMinutes'] as num).round();
    }
    int period(int start, int count) => List.generate(
      count,
      (i) => byDay[day(offset(DateTime.now(), -i - start))] ?? 0,
    ).fold<int>(0, (a, b) => a + b);
    final current = period(0, 7),
        previous = period(7, 7),
        delta = current - previous;
    final done = db.tasks.where(
      (e) =>
          e['completed'] &&
          (statsProject == '' || statsProject == e['projectId']),
    );
    final estimate = done.fold<int>(
      0,
      (sum, t) => sum + (t['estimatedPomodoros'] as int),
    );
    final used = done.fold<int>(
      0,
      (sum, t) => sum + (t['completedPomodoros'] as int),
    );
    final full = ss.where((s) => s['status'] == 'completed').length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        select('Project', statsProject, {'': 'All projects', ...projectNames}, (
          value,
        ) {
          statsProject = value;
          bar = null;
          refresh();
        }),
        gap(8),
        heading('Weekly review'),
        row(
          'Last 7 days',
          Icons.date_range_outlined,
          null,
          value: mins(current),
        ),
        row('Previous 7 days', Icons.history, null, value: mins(previous)),
        t(
          delta == 0
              ? 'Same focus time as the previous week.'
              : '${mins(delta.abs())} ${delta > 0 ? "more" : "less"} than the previous week.',
          lines: null,
          size: 16,
        ),
        gap(20),
        heading('Selected period'),
        row(
          'Average session',
          Icons.timer_outlined,
          null,
          value: mins(minutes(ss) / max(1, ss.length)),
        ),
        row('Completed', Icons.check, null, value: '$full / ${ss.length}'),
        row(
          'Daily goal met',
          Icons.flag_outlined,
          null,
          value:
              '${sums.values.where((m) => m >= cfg['dailyGoalMinutes']).length} days',
        ),
        row(
          'Peak hour',
          Icons.schedule,
          null,
          value: ss.isEmpty ? '—' : '$best:00',
        ),
        row(
          'Focus rating',
          Icons.star_outline,
          null,
          value: scores.isEmpty
              ? '—'
              : '${(scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(1)} / 5',
        ),
        gap(10),
        heading('Activity'),
        gap(10),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (int i = days - 1; i >= 0; i--)
              Builder(
                builder: (c) {
                  final d = offset(DateTime.now(), -i), m = sums[day(d)] ?? 0;
                  return Tooltip(
                    message: '${day(d)} · ${mins(m)}',
                    child: Container(
                      height: 19 * u,
                      width: 19 * u,
                      decoration: BoxDecoration(
                        color: m == 0
                            ? edge
                            : muted.withValues(
                                alpha: (m / cfg['dailyGoalMinutes']).clamp(
                                  .3,
                                  1.0,
                                ),
                              ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        gap(18),
        heading('Hourly focus'),
        gap(12),
        SizedBox(
          height: 96 * u,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (int i = 0; i < 24; i++)
                Expanded(
                  child: Tooltip(
                    message: '$i:00 · ${mins(hours[i])}',
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      height: 2 + 90 * u * hours[i] / max(1, hours.reduce(max)),
                      decoration: BoxDecoration(
                        color: hours[i] == 0
                            ? edge
                            : i == best
                            ? accent
                            : muted,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final l in ['12am', '6am', '12pm', '6pm', '12am'])
              t(l, size: 12),
          ],
        ),
        gap(18),
        heading('Yearly activity'),
        gap(10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            children: [
              for (int week = 52; week >= 0; week--)
                Column(
                  children: [
                    for (int i = 6; i >= 0; i--)
                      Builder(
                        builder: (c) {
                          final dateKey = day(
                                offset(DateTime.now(), -week * 7 - i),
                              ),
                              m = byDay[dateKey] ?? 0;
                          return Tooltip(
                            message: '$dateKey · ${mins(m)}',
                            child: Container(
                              width: 11,
                              height: 11,
                              margin: const EdgeInsets.all(1.5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: m == 0
                                    ? edge
                                    : muted.withValues(
                                        alpha: (m / cfg['dailyGoalMinutes'])
                                            .clamp(.28, 1.0),
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
            ],
          ),
        ),
        gap(10),
        t(
          'Scroll to see earlier weeks. Hold a day for details.',
          lines: null,
          size: 14,
        ),
        gap(18),
        heading('Interruptions'),
        gap(8),
        if (interruptions.isEmpty) t('No interruptions recorded.'),
        for (final e in interruptions.entries)
          row(
            e.key,
            Icons.pause_circle_outline,
            null,
            value: e.value.toString(),
          ),
        gap(18),
        heading('Task progress'),
        if (done.isNotEmpty) ...[
          gap(8),
          t(
            'Completed tasks · $estimate estimated cycles, $used logged.',
            size: 16,
            lines: null,
          ),
        ],
        for (final p in projectNames.entries)
          Builder(
            builder: (c) {
              final ts = db.tasks.where((x) => x['projectId'] == p.key);
              if (ts.isEmpty) return const SizedBox.shrink();
              return row(
                p.value,
                Icons.check_box_outlined,
                null,
                value:
                    '${ts.where((x) => x['completed']).length} / ${ts.length}',
              );
            },
          ),
        row('Session history', Icons.history, () => go(6)),
        gap(16),
      ],
    );
  }

  Widget calendar() {
    final first = DateTime(date.year, date.month),
        count = DateTime(date.year, date.month + 1, 0).day;
    final skipped = first.weekday % 7, weeks = ((skipped + count) / 7).ceil();
    final key = day(first).substring(0, 7);
    final days = db.history
        .where(
          (s) =>
              s['dateKey'].startsWith(key) &&
              (calFilter.isEmpty || s['projectId'] == calFilter),
        )
        .toList();
    final dots = days.map((s) => s['dateKey']).toSet();
    final due = <String, List<D>>{};
    for (final task in db.tasks) {
      if (task['completed'] == true ||
          calFilter.isNotEmpty && task['projectId'] != calFilter)
        continue;
      final deadline = _due(task);
      if (deadline != null) (due[deadline] ??= []).add(task);
    }
    final ss = days.where((s) => s['dateKey'] == day(date)).toList()
      ..sort((a, b) => a['startedAt'].compareTo(b['startedAt']));
    final cell = min(weeks == 4 ? 52 * u : 44 * u, h * .279 / weeks);
    void shift(int delta) {
      final next = DateTime(date.year, date.month + delta);
      date = day(DateTime.now()).startsWith(day(next).substring(0, 7))
          ? DateTime.now()
          : next;
      refresh();
    }

    return book([
      top('Calendar', [
        icon(Icons.add, () => logSession(date), 'Log a session'),
      ]),
      panel(
        Column(
          children: [
            SizedBox(
              height: 55 * u,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  icon(Icons.chevron_left, () => shift(-1), 'Previous month'),
                  Flexible(
                    child: tap(
                      heading(DateFormat('MMMM yyyy').format(date)),
                      () => sheet(
                        'Month summary',
                        (c, update) => Column(
                          children: [
                            t(
                              '${mins(minutes(days))} · ${days.length} sessions · ${dots.length} days',
                              size: 16,
                            ),
                            gap(12),
                            select(
                              'Filter by project',
                              calFilter,
                              {'': 'All projects', ...projectNames},
                              (v) {
                                calFilter = v;
                                refresh();
                                Navigator.pop(c);
                              },
                            ),
                            gap(12),
                            pill('Go to today', () {
                              date = DateTime.now();
                              refresh();
                              Navigator.pop(c);
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                  icon(Icons.chevron_right, () => shift(1), 'Next month'),
                ],
              ),
            ),
            if (calFilter.isNotEmpty)
              TextButton(
                onPressed: () {
                  calFilter = '';
                  refresh();
                },
                child: t('${db.project(calFilter)} ×'),
              ),
            SizedBox(
              height: 34 * u,
              child: Row(
                children: [
                  for (final label in 'SMTWTFS'.split(''))
                    Expanded(child: Center(child: t(label, size: 17))),
                ],
              ),
            ),
            line(),
            for (int r = 0; r < weeks; r++)
              Row(
                children: [
                  for (int col = 0; col < 7; col++)
                    Expanded(
                      child: Builder(
                        builder: (c) {
                          final n = r * 7 + col - skipped + 1,
                              dt = DateTime(date.year, date.month, n);
                          final sel = n == date.day;
                          if (n < 1 || n > count) return SizedBox(height: cell);
                          return tap(
                            SizedBox(
                              height: cell,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 170),
                                  width: cell - 2,
                                  height: cell - 2,
                                  decoration: BoxDecoration(
                                    color: sel ? accent : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      t(
                                        '$n',
                                        size: 20,
                                        weight: sel ? 700 : 490,
                                        color: sel
                                            ? page
                                            : day(dt) == day(DateTime.now())
                                            ? accent
                                            : text,
                                      ),
                                      if (due.containsKey(day(dt)))
                                        Positioned(
                                          right: 2,
                                          top: 3,
                                          child: dot(
                                            sel ? onPrimary : accent,
                                            5,
                                          ),
                                        ),
                                      if (dots.contains(day(dt)))
                                        Positioned(
                                          bottom: 2,
                                          child: dot(sel ? page : muted, 6),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            () {
                              date = dt;
                              refresh();
                              db.haptic();
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            gap(15),
            line(),
            SizedBox(
              height: 55 * u,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  heading(DateFormat('EEE, MMM d').format(date)),
                  t(mins(minutes(ss)), weight: 680),
                ],
              ),
            ),
            line(),
            for (final task in due[day(date)] ?? const <D>[])
              row(
                title(task),
                Icons.event_outlined,
                () => editTask(task),
                detail: 'Deadline · ${db.project(task['projectId'])}',
              ),
            if (ss.isEmpty && !date.isAfter(DateTime.now()))
              row(
                'No sessions · Log a session',
                Icons.add,
                () => logSession(date),
              ),
            for (final s in ss) sessionRow(s),
          ],
        ),
      ),
      gap(8),
      art('calendar', min(h * .225, 184 * u)),
    ]);
  }

  Widget sessionRow(D s) => tap(
    Container(
      constraints: BoxConstraints(minHeight: 44 * u),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: edge)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70 * u,
            child: t(
              DateFormat(
                'HH:mm',
              ).format(DateTime.parse(s['startedAt']).toLocal()),
            ),
          ),
          dot(projectColor(s['projectId'])),
          gap(12),
          Expanded(child: t(title(s), weight: 630)),
          gap(6),
          t("${s['durationMinutes']}m"),
        ],
      ),
    ),
    () => sheet(
      'Session details',
      (c, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(title(s)),
          gap(8),
          t(
            "${s['dateKey']} · ${mins(s['durationMinutes'])} · ${db.project(s['projectId'])}",
            lines: null,
          ),
          t(
            "${s['status']} · ${s['mode']} ${s['focusRating'] == null ? '' : '· ${s['focusRating']}/5'}",
            size: 16,
          ),
          if (s['note'] != null) t(s['note'], lines: null),
          row(
            'Interruption',
            Icons.notifications_off_outlined,
            () {
              Navigator.pop(c);
              sheet(
                'Interruption',
                (ctx, _) => Column(
                  children: [
                    for (final e in _interruptions.entries)
                      row(
                        e.value,
                        s['interruptionTag'] == e.key
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        () {
                          s['interruptionTag'] = e.key;
                          db.changed();
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              );
            },
            detail:
                _interruptions[s['interruptionTag']] ??
                (s['focusRating'] == null ? 'Not reviewed' : 'None'),
          ),
          row('Edit session', Icons.edit_outlined, () {
            Navigator.pop(c);
            logSession(DateTime.parse(s['startedAt']).toLocal(), s);
          }),
          row('Delete session', Icons.delete_outline, () async {
            if (await confirm('Delete session?', title(s))) {
              db.removeSession(s);
              if (c.mounted) Navigator.pop(c);
            }
          }, color: accent),
        ],
      ),
    ),
  );
  void logSession(DateTime selected, [D? existing]) {
    int duration = existing?['durationMinutes'] ?? cfg['focusMinutes'];
    final now = DateTime.now();
    final initial = existing == null
        ? now.subtract(Duration(minutes: duration))
        : DateTime.parse(existing['startedAt']).toLocal();
    DateTime dt = existing != null || day(selected) == day(now)
        ? initial
        : selected;
    TimeOfDay tm = TimeOfDay.fromDateTime(initial);
    String name = existing?['taskTitle'] ?? '',
        link = existing?['taskId'] ?? '',
        project =
            existing?['projectId'] ??
            (calFilter.isEmpty || db.archived(calFilter)
                ? 'general'
                : calFilter),
        note = existing?['note'] ?? '',
        status = existing?['status'] ?? 'completed',
        mode = existing?['mode'] ?? 'focus',
        tag = existing?['interruptionTag'] ?? '',
        rating = existing?['focusRating']?.toString() ?? '',
        error = '';
    bool saved = false, tagChanged = false;
    final links = {
      '': 'No linked task',
      for (final t in db.tasks) t['id'] as String: title(t),
    };
    sheet(
      existing == null ? 'Log a session' : 'Edit session',
      (c, update) => Column(
        children: [
          field('Session name (optional)', (v) => name = v, initial: name),
          select(
            'Linked task',
            link,
            links,
            (v) => update(() {
              link = v;
              if (v.isNotEmpty)
                project = db.tasks.firstWhere((t) => t['id'] == v)['projectId'];
            }),
          ),
          KeyedSubtree(
            key: ValueKey(link),
            child: select(
              'Project',
              project,
              writableProjects(project),
              (v) => project = v,
            ),
          ),
          row('Date', Icons.calendar_today_outlined, () async {
            final out = await showDatePicker(
              context: c,
              initialDate: dt,
              firstDate: DateTime(min(1970, dt.year)),
              lastDate: DateTime(max(2100, dt.year), 12, 31),
            );
            if (out != null && c.mounted) update(() => dt = out);
          }, value: day(dt)),
          row('Start time', Icons.schedule, () async {
            final out = await showTimePicker(context: c, initialTime: tm);
            if (out != null && c.mounted) update(() => tm = out);
          }, value: tm.format(c)),
          field(
            'Minutes',
            (v) => duration = int.tryParse(v) ?? 0,
            initial: '$duration',
            number: true,
          ),
          select('Status', status, {
            'completed': 'Completed',
            'partial': 'Partial',
          }, (v) => status = v),
          select('Mode', mode, {
            'focus': 'Focus',
            'flow': 'Flowmodoro',
          }, (v) => mode = v),
          field('Notes', (v) => note = v, initial: note, lines: 2),
          select('Focus rating', rating, {
            '': 'Unrated',
            for (int i = 1; i <= 5; i++) '$i': '$i / 5',
          }, (v) => rating = v),
          select('Interruption', tag, _interruptions, (v) {
            tag = v;
            tagChanged = true;
          }),
          if (error.isNotEmpty) t(error, color: accent, lines: null),
          gap(12),
          pill('Save session', () {
            if (saved) return;
            if (duration < 1 || duration > 1440) {
              update(() => error = 'Use 1 to 1440 minutes.');
              return;
            }
            final sameStart =
                existing != null &&
                day(dt) == day(initial) &&
                tm == TimeOfDay.fromDateTime(initial);
            final unchanged =
                sameStart && duration == existing['durationMinutes'];
            final start = sameStart
                ? initial
                : DateTime(dt.year, dt.month, dt.day, tm.hour, tm.minute);
            final end = unchanged
                ? DateTime.parse(existing['endedAt'])
                : start.add(Duration(minutes: duration));
            if (!unchanged) {
              if (end.isAfter(DateTime.now())) {
                update(
                  () => error = 'Choose a session that has already ended.',
                );
                return;
              }
              if ((db.inSession && end.isAfter(DateTime.parse(db.started!))) ||
                  db.sessions.any(
                    (s) =>
                        s != existing &&
                        work(s) &&
                        start.isBefore(DateTime.parse(s['endedAt'])) &&
                        end.isAfter(DateTime.parse(s['startedAt'])),
                  )) {
                update(() => error = 'This overlaps another session.');
                return;
              }
            }
            final entry = <String, dynamic>{
              'id': uid(),
              'source': 'manual',
              ...?existing,
              'taskTitle': name.trim().isEmpty
                  ? (link.isEmpty ? 'Focus session' : links[link])
                  : name.trim(),
              'projectId': project,
              'startedAt': sameStart
                  ? existing['startedAt']
                  : start.toUtc().toIso8601String(),
              'endedAt': unchanged
                  ? existing['endedAt']
                  : end.toUtc().toIso8601String(),
              'dateKey': unchanged ? existing['dateKey'] : day(end.toLocal()),
              'durationMinutes': duration,
              'plannedMinutes': existing?['source'] == 'timer'
                  ? existing!['plannedMinutes']
                  : duration,
              'status': status,
              'mode': mode,
              'note': note.trim(),
              if (tagChanged) 'interruptionTag': tag,
            };
            if (link.isEmpty) {
              entry.remove('taskId');
            } else {
              entry['taskId'] = link;
            }
            if (rating.isEmpty) {
              entry.remove('focusRating');
            } else {
              entry['focusRating'] = int.parse(rating);
            }
            saved = true;
            date = DateTime.parse(entry['dateKey']);
            if (calFilter != project) calFilter = '';
            bar = null;
            db.saveSession(existing, entry);
            Navigator.pop(c);
          }),
        ],
      ),
    );
  }
}
