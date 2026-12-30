part of 'main.dart';

extension Rewards on Lake {
  String get palette =>
      cfg['palette'] != 'classic' && db.progress.earned(cfg['palette'])
      ? cfg['palette']
      : 'classic';
  Color get paletteInk => palette == 'mint'
      ? (night ? const Color(0xff89f3ca) : const Color(0xff005b48))
      : (night ? const Color(0xffe2c6ff) : const Color(0xff59298c));
  Color shadeSurface(Color base, {double strength = .32}) {
    if (palette == 'classic') return base;
    final tone = palette == 'mint'
        ? (night ? const Color(0xff033d3c) : const Color(0xff9becce))
        : (night ? const Color(0xff39275d) : const Color(0xffe2c3ff));
    return Color.lerp(base, tone, strength)!;
  }

  Widget rewardThemes() => block('Glass themes', [
    for (final (key, name, detail, a, b) in [
      ('classic', 'Cadence', 'Original colours', 0xffffe0b3, 0xffb54311),
      (
        'mint',
        'Wild Mint',
        '45 focus minutes in a day',
        0xff95f2c5,
        0xff036759,
      ),
      ('iris', 'Iris', '5 focus days in one week', 0xffedc9ff, 0xff592183),
    ])
      Builder(
        builder: (_) {
          final earned = db.progress.earned(key);
          final selected = palette == key;
          return tap(
            Padding(
              padding: EdgeInsets.symmetric(vertical: 9 * u),
              child: Row(
                children: [
                  Container(
                    height: 42 * u,
                    width: 42 * u,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(a), Color(b)],
                      ),
                      borderRadius: BorderRadius.circular(15 * u),
                      border: Border.all(color: Colors.white70),
                    ),
                    child: Icon(
                      key == 'mint'
                          ? Icons.eco_outlined
                          : key == 'iris'
                          ? Icons.auto_awesome_rounded
                          : Icons.wb_sunny_outlined,
                      color: Colors.white,
                      size: 22 * u,
                    ),
                  ),
                  gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        t(name, weight: 700),
                        t(detail, size: 14, color: muted, lines: 2),
                      ],
                    ),
                  ),
                  gap(5),
                  if (!earned)
                    Icon(Icons.lock_outline_rounded, color: muted)
                  else if (selected)
                    Icon(Icons.check_circle_rounded, color: accent)
                  else
                    t('Apply', size: 16, color: accent, weight: 680),
                ],
              ),
            ),
            earned
                ? () {
                    cfg['palette'] = key;
                    cfg['hue'] = -1.0;
                    db.haptic();
                    db.changed();
                  }
                : null,
          );
        },
      ),
    gap(6),
    t(
      'Applies to glass, page colours and accents. Your wallpaper and clock schedule stay the same.',
      size: 14,
      color: muted,
      lines: null,
    ),
  ]);

  Widget missions() {
    final p = db.progress;
    final today = day(nowLocal),
        monday = day(offset(nowLocal, 1 - nowLocal.weekday));
    final end = offset(nowLocal, 7 - nowLocal.weekday);
    Widget goal(String label, int value, int target, int bonus) => Column(
      children: [
        gap(10),
        Row(
          children: [
            if (value >= target) ...[
              Icon(Icons.verified_rounded, color: accent, size: 20 * u),
              gap(5),
            ],
            Expanded(child: t(label, size: 16, weight: 670, lines: 2)),
            t(
              '${min(target, value)}/$target  ·  +$bonus XP',
              size: 14,
              weight: 680,
              color: value >= target ? accent : muted,
            ),
          ],
        ),
        gap(8),
        meter(value, target),
        gap(7),
      ],
    );
    return block('Missions', [
      t('Today', size: 15, color: muted, weight: 650),
      goal('Focus minutes', p.completedMinutes[today] ?? 0, 45, 20),
      gap(9),
      line(),
      gap(10),
      t(
        'This week · through ${DateFormat('MMM d').format(end)}',
        size: 15,
        color: muted,
        weight: 650,
      ),
      goal('Sessions', p.weekCounts[monday] ?? 0, 8, 40),
      goal('Active days', p.weekDays[monday] ?? 0, 5, 55),
      gap(8),
      t(
        'Only completed sessions count. XP is added automatically. Weekly missions reset on Monday.',
        size: 14,
        color: muted,
        lines: null,
      ),
    ]);
  }

  Widget medalRow(String label, int value, int goal, String units) {
    final earned = value >= goal;
    return tap(
      Padding(
        padding: EdgeInsets.symmetric(vertical: 4 * u),
        child: Row(
          children: [
            _medal(label, earned, 49),
            gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  t(label, size: 19, weight: 720),
                  gap(3),
                  t(
                    '${min(value, goal)} / $goal $units',
                    size: 14,
                    color: muted,
                    lines: 2,
                  ),
                  if (!earned) ...[gap(7), meter(value, goal)],
                ],
              ),
            ),
          ],
        ),
      ),
      () {
        sheet(
          label,
          (ctx, _) => Column(
            children: [
              _medal(label, earned, 102),
              gap(16),
              heading(earned ? 'Badge earned' : 'Keep going'),
              gap(10),
              t('$value of $goal $units', lines: null, align: TextAlign.center),
              gap(14),
              meter(value, goal),
            ],
          ),
        );
      },
    );
  }

  Widget _medal(String label, bool earned, double size) {
    final glyph = label == 'Iris'
        ? Icons.auto_awesome_rounded
        : label == 'Wild Mint'
        ? Icons.eco_rounded
        : label.contains('Streak')
        ? Icons.local_fire_department_rounded
        : label.contains('Hours')
        ? Icons.timelapse_rounded
        : Icons.emoji_events_rounded;
    return TweenAnimationBuilder<double>(
      key: ValueKey('$label-$earned'),
      duration: earned ? glide * 2.2 : Duration.zero,
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0, end: 1),
      builder: (_, v, child) => Transform.rotate(
        angle: (1 - v) * -.65,
        child: Transform.scale(scale: .6 + .4 * v, child: child),
      ),
      child: Container(
        width: size * u,
        height: size * u,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: earned
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xffffefba),
                    Color(0xffffbd54),
                    Color(0xffc86a26),
                  ],
                )
              : null,
          color: earned ? null : edge.withValues(alpha: .09),
          border: Border.all(color: earned ? milk : edge, width: 2),
          boxShadow: earned
              ? [
                  const BoxShadow(
                    color: Color(0x3ada7a25),
                    offset: Offset(0, 4),
                    blurRadius: 9,
                  ),
                ]
              : null,
        ),
        child: Icon(
          earned ? glyph : Icons.lock_outline_rounded,
          color: earned ? const Color(0xff713914) : muted,
          size: size * .56 * u,
        ),
      ),
    );
  }
}
