part of 'main.dart';

extension ProgressPages on Lake {
  void sleepMenu([StateSetter? parent]) {
    sheet<void>(
      'Sleep timer',
      (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          t(
            cfg['backgroundAudio']
                ? 'Play until the selected time, even with the screen locked. Focus keeps running when sound stops.'
                : 'Sound pauses when you leave Cadence. The sleep timer keeps counting down.',
            size: 16,
            lines: null,
            color: muted,
          ),
          gap(10),
          for (final m in [5, 15, 30, 45, 60, 90, 0])
            row(
              m == 0 ? 'Off' : mins(m),
              m == 0 ? Icons.volume_off_outlined : Icons.bedtime_outlined,
              () {
                db.haptic();
                db.monitor = false;
                db.setSleep(m);
                parent?.call(() {});
                Navigator.pop(ctx);
              },
              value: m == 0
                  ? null
                  : DateFormat(
                      'HH:mm',
                    ).format(DateTime.now().add(Duration(minutes: m))),
            ),
        ],
      ),
    );
  }

  Widget block(String name, List<Widget> widgets) => panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [gap(5), heading(name), gap(10), ...widgets, gap(6)],
    ),
  );
  Widget meter(num a, num b) => TweenAnimationBuilder<double>(
    duration: glide * 1.4,
    curve: ease,
    tween: Tween(begin: 0, end: (a / max(1, b)).clamp(0.0, 1.0)),
    builder: (_, v, child) => LinearProgressIndicator(
      value: v,
      backgroundColor: edge,
      color: accent,
      minHeight: 8 * u,
      borderRadius: BorderRadius.circular(12),
    ),
  );
  Widget goals() {
    final stats = db.progress,
        xp = stats.xp,
        today = day(nowLocal),
        streak = stats.active(nowLocal);
    final done = stats.counts[today] ?? 0,
        goal = cfg['dailyGoalMinutes'] as int,
        used = stats.totals[today] ?? 0;
    final next = streakBonuses.keys.where((k) => k > stats.longest).firstOrNull;
    final level = stats.level;
    return book([
      top('Goals & XP', [
        icon(Icons.emoji_events_outlined, () => go(7), 'All badges'),
      ]),
      block('Level $level', [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: t('$xp XP', size: 42, serif: true, weight: 720)),
            t(
              '${level * 100 - xp} XP to level ${level + 1}',
              size: 14,
              color: muted,
            ),
          ],
        ),
        gap(9),
        meter(xp % 100, 100),
        gap(12),
        t(
          'Earn 10 XP per completed session plus 1 XP per focused minute in it.',
          lines: null,
          size: 15,
          color: muted,
        ),
      ]),
      block('Today', [
        row(
          'Daily focus',
          Icons.track_changes_rounded,
          advanced,
          value: '${mins(used)} / ${mins(goal)}',
        ),
        meter(used, goal),
        gap(7),
        row(
          'Finish two sessions',
          done >= 2 ? Icons.check_circle_rounded : Icons.timelapse_rounded,
          null,
          value: done >= 2 ? '+15 XP' : '$done/2',
          detail: done >= 2 ? 'Daily challenge complete' : 'Earn 15 bonus XP',
        ),
        meter(done, 2),
      ]),
      missions(),
      block('Focus streak', [
        Row(
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: accent,
              size: 32 * u,
            ),
            gap(4),
            Expanded(
              child: t(
                '$streak ${streak == 1 ? 'day' : 'days'}',
                weight: 720,
                size: 23,
              ),
            ),
            t('Best · ${stats.longest}', size: 16, color: muted),
          ],
        ),
        gap(8),
        t(
          next == null
              ? 'All streak bonuses earned.'
              : 'Complete a session each day. Reach $next days for +${streakBonuses[next]} XP.',
          lines: null,
          size: 15,
        ),
        gap(10),
        Row(
          children: [
            for (final k in streakBonuses.keys)
              Expanded(
                child: Column(
                  children: [
                    Icon(
                      stats.longest >= k
                          ? Icons.verified_rounded
                          : Icons.lock_outline_rounded,
                      color: stats.longest >= k ? accent : muted,
                      size: 23 * u,
                    ),
                    gap(3),
                    t('$k days', size: 14),
                    t('+${streakBonuses[k]} XP', size: 13, color: muted),
                  ],
                ),
              ),
          ],
        ),
      ]),
      rewardThemes(),
      block('Reward wallpapers', [
        for (final e in unlocks.entries)
          row(
            scenes[e.key]!,
            _sceneInfo[e.key]!.$1,
            xp < e.value
                ? null
                : () {
                    cfg['scene'] = e.key;
                    db.changed();
                    go(0);
                  },
            detail: xp < e.value
                ? '${e.value - xp} XP left'
                : 'Unlocked at ${e.value} XP',
            end: xp < e.value
                ? Icon(Icons.lock_outline, color: muted)
                : t(
                    cfg['scene'] == e.key ? 'Active' : 'Apply',
                    weight: 700,
                    color: accent,
                  ),
          ),
      ]),
      inset(
        pill('Weekly report', () => go(11), symbol: Icons.insights_rounded),
      ),
      gap(10),
    ]);
  }

  Widget weekly() {
    final now = nowLocal;
    final start = offset(now, 1 - now.weekday - 7 * weekOffset),
        end = offset(start, 6);
    final span = weekOffset == 0 ? now.weekday : 7;
    final stats = db.progress;
    final values = [
      for (int i = 0; i < 7; i++) stats.totals[day(offset(start, i))] ?? 0,
    ];
    final total = values.take(span).fold<int>(0, (a, b) => a + b);
    int prior = 0, completed = 0;
    for (int i = 0; i < span; i++) {
      prior += stats.totals[day(offset(start, i - 7))] ?? 0;
      completed += stats.counts[day(offset(start, i))] ?? 0;
    }
    final peak = values.take(span).reduce(max), best = values.indexOf(peak);
    final groups = <String, int>{}, buckets = <String, int>{};
    final first = day(start), last = day(offset(start, span - 1));
    for (final item in db.history) {
      final String d = item['dateKey'];
      if (d.compareTo(first) < 0 || d.compareTo(last) > 0) continue;
      final m = (item['durationMinutes'] as num).round(),
          name = db.project(item['projectId']);
      final hour = DateTime.parse(item['startedAt']).toLocal().hour;
      final slot = hour < 6
          ? 'Late night'
          : hour < 12
          ? 'Morning'
          : hour < 17
          ? 'Afternoon'
          : hour < 21
          ? 'Evening'
          : 'Night';
      groups[name] = (groups[name] ?? 0) + m;
      buckets[slot] = (buckets[slot] ?? 0) + m;
    }
    String leader(Map<String, int> map) => map.isEmpty
        ? '—'
        : map.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final fmt = DateFormat('MMM d');
    final dateLabel = '${fmt.format(start)} – ${fmt.format(end)}';
    final diff = total - prior;
    final goal = cfg['dailyGoalMinutes'] as int;
    final met = values.take(span).where((v) => v >= goal).length;
    final delta = diff == 0
        ? 'Same focus time'
        : '${mins(diff.abs())} ${diff > 0 ? 'more' : 'less'}';
    final strongest = DateFormat('EEEE').format(offset(start, best));
    final summary = total == 0
        ? 'Complete a focus session to start your report.'
        : '$strongest led with ${mins(peak)}. ${leader(buckets)} sessions accounted for ${mins(buckets[leader(buckets)] ?? 0)} of your focus time.';
    return book([
      top('Weekly report', []),
      inset(
        Row(
          children: [
            icon(Icons.chevron_left, () {
              weekOffset++;
              refresh();
            }, 'Previous week'),
            Expanded(
              child: tap(
                t(dateLabel, weight: 700, align: TextAlign.center),
                () {
                  weekOffset = 0;
                  refresh();
                },
              ),
            ),
            icon(
              Icons.chevron_right,
              weekOffset > 0
                  ? () {
                      weekOffset--;
                      refresh();
                    }
                  : null,
              'Next week',
            ),
          ],
        ),
      ),
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            t(mins(total), size: 49, weight: 710, serif: true),
            gap(2),
            t(
              '$delta ${diff == 0 ? 'as' : 'than'} ${span == 7 ? 'the previous week' : 'the same days last week'}',
              lines: null,
              size: 15,
              color: muted,
            ),
            gap(18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        if (values[i] > 0)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: t(mins(values[i]), size: 12, weight: 650),
                          ),
                        gap(4),
                        TweenAnimationBuilder<double>(
                          duration: glide * 1.5,
                          curve: ease,
                          tween: Tween(begin: 0, end: values[i] / max(1, peak)),
                          builder: (_, v, child) => Container(
                            height: (5 + 108 * v) * u,
                            width: 26 * u,
                            decoration: BoxDecoration(
                              color: i >= span || values[i] == 0
                                  ? edge
                                  : i == best
                                  ? accent
                                  : muted,
                              borderRadius: BorderRadius.circular(10 * u),
                            ),
                          ),
                        ),
                        gap(6),
                        t(DateFormat('EEE').format(offset(start, i)), size: 14),
                      ],
                    ),
                  ),
              ],
            ),
            gap(8),
          ],
        ),
      ),
      block('Week in numbers', [
        row(
          'Completed',
          Icons.check_circle_outline,
          null,
          value: '$completed sessions',
        ),
        row(
          'Goal reached',
          Icons.track_changes_rounded,
          null,
          value: '$met of $span days',
        ),
        row(
          'Daily average',
          Icons.timelapse_outlined,
          null,
          value: mins(total / span),
        ),
        if (groups.isNotEmpty)
          row(
            leader(groups),
            Icons.folder_outlined,
            null,
            detail: 'Top project',
            value: mins(groups[leader(groups)]!),
          ),
      ]),
      block('Focus pattern', [t(summary, size: 17, lines: null)]),
      inset(
        row('Goals & rewards', Icons.workspace_premium_outlined, () => go(10)),
      ),
    ]);
  }

  Widget celebration(D session) {
    final p = db.progress;
    final previous = Progress(
      db.sessions.where((v) => v['id'] != session['id']),
    );
    final gain = p.xp - previous.xp;
    final reward = unlocks.entries
        .where((e) => previous.xp < e.value && p.xp >= e.value)
        .lastOrNull;
    return Column(
      children: [
        SizedBox(
          height: 115 * u,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            duration: glide == Duration.zero
                ? Duration.zero
                : const Duration(milliseconds: 1650),
            tween: Tween(begin: 0, end: 1),
            builder: (_, v, child) =>
                CustomPaint(painter: _Burst(v, accent, muted), child: child),
            child: Sprout(max(0, db.plants - 1), night),
          ),
        ),
        gap(8),
        t(
          '+$gain XP  ·  Level ${p.level}',
          size: 23,
          weight: 780,
          color: accent,
        ),
        for (final (key, name) in [('mint', 'Wild Mint'), ('iris', 'Iris')])
          if (p.earned(key) && !previous.earned(key))
            t('$name theme unlocked', size: 17, weight: 710, color: accent),
        if (reward != null)
          t('${scenes[reward.key]} unlocked', size: 17, weight: 660),
      ],
    );
  }
}

class _Burst extends CustomPainter {
  final double v;
  final Color accent, leaf;
  const _Burst(this.v, this.accent, this.leaf);
  @override
  void paint(Canvas c, Size size) {
    if (v == 1) return;
    final p = Paint();
    for (int i = 0; i < 42; i++) {
      final a = (v * 1.35 - i % 5 * .065).clamp(0.0, 1.0);
      if (a == 0 || a == 1) continue;
      final x =
          size.width * .5 +
          (i.isEven ? 1 : -1) *
              size.width *
              (.12 + .36 * (i * 23 % 41) / 41) *
              Curves.easeOutCubic.transform(a);
      final y = size.height * (.75 - (1.6 + i % 6 * .28) * a + 2.75 * a * a);
      if (y < 0 || y > size.height) continue;
      c.save();
      c.translate(x, y);
      c.rotate(i + a * 7);
      p.color = [
        accent,
        leaf,
        const Color(0xffeaad4a),
      ][i % 3].withValues(alpha: sin(pi * a));
      c.drawOval(const Rect.fromLTWH(-2, -5, 4, 10), p);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Burst old) => v != old.v;
}
