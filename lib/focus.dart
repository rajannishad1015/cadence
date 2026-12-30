part of 'main.dart';

extension FocusScreen on Lake {
  void togglePlay() {
    if (!db.running) zen = true;
    db.toggle();
  }

  Widget segments(
    List<String> labels,
    int selected,
    ValueChanged<int> onChange,
  ) => SizedBox(
    height: 46 * u,
    child: rail(
      labels.length,
      selected,
      change: onChange,
      Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                selected: i == selected,
                child: tap(
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: t(
                        label,
                        size: 16.5,
                        weight: i == selected ? 730 : 530,
                        color: i == selected ? primary : text,
                      ),
                    ),
                  ),
                  () {
                    db.haptic();
                    onChange(i);
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );
  Widget focusPage() {
    final height = max(h, 485.0), d = min(w * .79, height * .404);
    final mode = db.mode, flow = db.flow;
    final label = db.running
        ? 'Pause'
        : db.elapsed > 0
        ? 'Resume'
        : flow
        ? 'Start flow'
        : db.focus
        ? 'Start focus'
        : 'Start break';
    final info = zen
        ? (db.focus ? (db.task?['title'] ?? modes[mode]!) : modes[mode]!)
        : flow
        ? 'Flowmodoro'
        : db.focus
        ? 'Session ${min<int>(db.cycles + 1, cfg['longBreakInterval'])} of ${cfg['longBreakInterval']}'
        : modes[mode]!;
    final bottom = zen ? height * .069 : nav + height * .009;
    final dockHeight = min(height * .07, 62.0).clamp(43.0, 63.0);
    final clockY = zen
        ? height * .096
        : max(height * .169, height * .365 - d / 2);
    Widget orb(IconData glyph, VoidCallback action, String title) => lens(
      SizedBox.square(dimension: dockHeight, child: icon(glyph, action, title)),
      blur: 9,
    );
    return SingleChildScrollView(
      physics: h < 485 ? null : const NeverScrollableScrollPhysics(),
      child: SizedBox(
        width: w,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: LakeView(
                  scenery,
                  phase,
                  clockY + d / 2,
                  d,
                  !deep &&
                      db.foreground &&
                      cfg['livingLake'] &&
                      glide != Duration.zero &&
                      (ModalRoute.isCurrentOf(context) ?? true),
                  glide,
                  contact,
                  weather: weather,
                  quality: economical ? 'save' : cfg['quality'],
                ),
              ),
            ),
            Positioned(
              left: 14 * u,
              right: 14 * u,
              top: 0,
              height: height * .088,
              child: AnimatedSwitcher(
                duration: glide * .65,
                child: Row(
                  key: ValueKey(zen),
                  children: [
                    if (zen)
                      lens(
                        icon(
                          deep
                              ? Icons.shield_moon_outlined
                              : Icons.keyboard_arrow_down,
                          leaveFocus,
                          deep ? 'Leave Deep Focus' : 'Exit Zen',
                          size: 31,
                        ),
                      )
                    else
                      tap(
                        Row(
                          children: [
                            gap(8),
                            SunLogo(31 * u, accent),
                            gap(9),
                            t('Cadence', size: 32, serif: true, weight: 610),
                          ],
                        ),
                        () => more(quick: true),
                      ),
                    if (deep) ...[
                      gap(8),
                      t('Deep Focus', weight: 700, size: 18),
                    ],
                    const Spacer(),
                    if (!deep)
                      lens(
                        icon(
                          zen ? Icons.volume_up_outlined : Icons.graphic_eq,
                          audio,
                          'Ambient mixer',
                          size: 24,
                        ),
                      ),
                    if (!zen) ...[
                      gap(7),
                      lens(
                        icon(
                          Icons.settings_outlined,
                          () => go(4),
                          'Settings',
                          size: 24,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(
              top: height * .088,
              left: 17 * u,
              right: 17 * u,
              height: height * .057,
              child: IgnorePointer(
                ignoring: zen,
                child: AnimatedOpacity(
                  duration: glide * .6,
                  opacity: zen ? 0 : 1,
                  child: segments(
                    [
                      flow ? 'Flowmodoro' : 'Focus',
                      'Short break',
                      'Long break',
                    ],
                    db.focus
                        ? 0
                        : mode == 'shortBreak'
                        ? 1
                        : 2,
                    (i) {
                      if (i ==
                          (db.focus
                              ? 0
                              : mode == 'shortBreak'
                              ? 1
                              : 2)) {
                        presets();
                        return;
                      }
                      db.reset(['focus', 'shortBreak', 'longBreak'][i]);
                    },
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: glide,
              curve: ease,
              left: (w - d) / 2,
              top: clockY,
              width: d,
              height: d,
              child: AnimatedScale(
                scale: presented || glide == Duration.zero ? 1 : .94,
                duration: glide * 1.28,
                curve: Curves.easeOutQuart,
                child: Listener(
                  onPointerDown: (event) {
                    if (deep) return;
                    contact.value = null;
                    contact.value =
                        event.localPosition + Offset((w - d) / 2, clockY);
                  },

                  child: GestureDetector(
                    onTap: deep ? null : presets,
                    onVerticalDragEnd: deep
                        ? null
                        : (d) {
                            final speed = d.primaryVelocity ?? 0;
                            if (speed > 170 && zen) leaveFocus();
                            if (speed < -170 && !zen) {
                              db.haptic();
                              zen = true;
                              refresh();
                            }
                          },
                    child: RepaintBoundary(
                      child: Glass(
                        Padding(
                          padding: EdgeInsets.all(d * .028),
                          child: ListenableBuilder(
                            listenable: db.seconds,
                            builder: (_, child) {
                              final value = clock(
                                flow ? db.elapsed : db.remaining,
                              );
                              final progress = flow
                                  ? db.elapsed % 1500 / 1500
                                  : db.elapsed / max(1, db.duration(mode));
                              return CustomPaint(
                                painter: Dial(
                                  text,
                                  accent,
                                  progress.clamp(0, 1),
                                  cfg['dial'],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      top: d * (zen ? .296 : .27),
                                      width: d * .83,
                                      height: d * .295,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: AnimatedSwitcher(
                                          duration: glide * .43,
                                          child: Text(
                                            value,
                                            key: ValueKey(value),
                                            style:
                                                style(
                                                  d * .247 / u,
                                                  weight:
                                                      cfg['dial'] == 'simple'
                                                      ? 470
                                                      : 748,
                                                  serif: cfg['dial'] == 'dots',
                                                ).copyWith(
                                                  height: 1,
                                                  letterSpacing: -d * .012,
                                                  fontFeatures: const [
                                                    ui.FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: d * .586,
                                      width: d * .72,
                                      child: t(
                                        info,
                                        size: d * .054 / u,
                                        align: TextAlign.center,
                                        weight: 570,
                                      ),
                                    ),
                                    if (!zen && db.focus && !flow)
                                      Positioned(
                                        top: d * .69,
                                        child: Row(
                                          children: [
                                            for (
                                              int i = 0;
                                              i < cfg['longBreakInterval'];
                                              i++
                                            )
                                              Padding(
                                                padding: EdgeInsets.all(
                                                  d * .01,
                                                ),
                                                child: dot(
                                                  i <= db.cycles
                                                      ? accent
                                                      : edge,
                                                  d * .033 / u,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        dark: night,
                        blur: 4,
                        lift: 1.25,
                        tint: night
                            ? const Color(0x68132e46)
                            : const Color(0x62fff9eb),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: glide,
              curve: ease,
              left: 18 * u,
              right: 18 * u,
              bottom: bottom + dockHeight + height * .016,
              child: IgnorePointer(
                ignoring: zen,
                child: AnimatedOpacity(
                  duration: glide * .55,
                  opacity: zen ? 0 : 1,
                  child: Center(
                    child: lens(
                      tap(
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16 * u,
                            vertical: 10 * u,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                color: text,
                                size: 20 * u,
                              ),
                              gap(7),
                              Flexible(
                                child: t(
                                  db.task?['title'] ?? 'Choose a task',
                                  weight: 650,
                                  size: 17,
                                ),
                              ),
                              gap(6),
                              Icon(
                                Icons.expand_more_rounded,
                                color: text,
                                size: 20 * u,
                              ),
                            ],
                          ),
                        ),
                        chooseTask,
                      ),
                      blur: 8,
                    ),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: glide,
              curve: ease,
              left: (zen ? 62 : 22) * u,
              right: (zen ? 62 : 22) * u,
              bottom: bottom,
              child: Row(
                children: [
                  if (!deep)
                    orb(
                      Icons.replay_rounded,
                      () => db.reset(mode),
                      'Reset timer',
                    ),
                  gap(13),
                  Expanded(
                    child: Center(
                      child: AnimatedContainer(
                        duration: glide,
                        curve: ease,
                        height: zen ? 74 * u : dockHeight,
                        width: zen ? 74 * u : w * .64,
                        child: jewel(
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                db.running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: onPrimary,
                                size: zen ? 34 * u : 30 * u,
                              ),
                              if (!zen) ...[
                                gap(5),
                                Flexible(
                                  child: t(
                                    label,
                                    size: 20,
                                    weight: 700,
                                    color: onPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          togglePlay,
                          label: zen ? label : null,
                        ),
                      ),
                    ),
                  ),
                  gap(13),
                  if (!deep)
                    orb(
                      zen ? Icons.skip_next_rounded : Icons.fullscreen_rounded,
                      zen
                          ? () => db.finish(skip: true)
                          : () {
                              zen = true;
                              refresh();
                            },
                      zen ? 'Skip' : 'Enter Zen',
                    ),
                ],
              ),
            ),
            if (zen && db.focus && (!deep || flow))
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: bottom,
                child: ListenableBuilder(
                  listenable: db.seconds,
                  builder: (_, child) => db.elapsed < 60
                      ? const SizedBox.shrink()
                      : tap(
                          Center(
                            child: t(
                              flow
                                  ? 'Finish flow'
                                  : 'Finish & log ${mins(db.elapsed / 60)}',
                              size: 15,
                            ),
                          ),
                          () => db.finish(early: true),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void chooseTask() {
    if (db.inSession) {
      message('Finish or reset the session before switching tasks.');
      return;
    }
    sheet(
      'Focus on',
      (c, _) => Column(
        children: [
          row('Open session', Icons.timer_outlined, () {
            db.pick(null);
            Navigator.pop(c);
          }),
          for (final task in db.tasks.where(
            (t) => !t['completed'] && !db.archived(t['projectId']),
          ))
            row(
              title(task),
              db.blocked(task)
                  ? Icons.lock_outline
                  : db.task == task
                  ? Icons.check_circle
                  : Icons.circle_outlined,
              db.blocked(task)
                  ? null
                  : () {
                      db.pick(task['id']);
                      Navigator.pop(c);
                    },
            ),
          row('Add or manage tasks', Icons.add, () {
            Navigator.pop(c);
            go(1);
          }),
        ],
      ),
    );
  }

  void presets() => sheet(
    'Timer modes & presets',
    (c, update) => Column(
      children: [
        t(
          'Today · ${mins(minutes(db.forDay(DateTime.now())))} of ${mins(cfg['dailyGoalMinutes'])}',
          size: 16,
        ),
        toggle('deepFocus', 'Deep Focus', Icons.shield_moon_outlined, update),
        if (db.focus && db.elapsed >= 60)
          row('Finish & log', Icons.done, () {
            Navigator.pop(c);
            db.finish(early: true);
          }),
        row('Skip to next phase', Icons.skip_next, () {
          Navigator.pop(c);
          db.finish(skip: true);
        }),
        line(),
        if (db.running)
          t('Pause to change timer mode', size: 15)
        else ...[
          for (final (id, name, a, b, d) in [
            ('classic', 'Classic 25 / 5', 25, 5, 15),
            ('deepWork', 'Deep Work 50 / 10', 50, 10, 20),
            ('sprint', 'Sprint 15 / 3', 15, 3, 10),
          ])
            row(name, Icons.timer_outlined, () {
              cfg.addAll({
                'focusMinutes': a,
                'shortBreakMinutes': b,
                'longBreakMinutes': d,
                'activePreset': id,
              });
              db.reset('focus');
              Navigator.pop(c);
              go(0);
            }),
          row(db.flow ? 'Pomodoro' : 'Flowmodoro', Icons.all_inclusive, () {
            db.reset(db.flow ? 'focus' : 'flow');
            Navigator.pop(c);
            go(0);
          }),
        ],
        row('Custom intervals', Icons.settings_outlined, () {
          Navigator.pop(c);
          go(4);
        }),
      ],
    ),
  );
  void reflection(D s) {
    int rating = 5;
    String note = '', tag = '';
    sheet(
      s['status'] == 'completed' ? 'Session complete' : 'Session logged',
      (c, update) => Column(
        children: [
          if (s['status'] == 'completed') ...[
            celebration(s),
            tap(
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8 * u),
                child: t(
                  'New plant in Focus Garden  ›',
                  color: accent,
                  weight: 700,
                  size: 17,
                ),
              ),
              () {
                Navigator.pop(c);
                go(8);
              },
            ),
          ],
          t('${mins(s['durationMinutes'])} · ${title(s)}'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => update(() => rating = i),
                  icon: Icon(
                    i <= rating ? Icons.star_rounded : Icons.star_outline,
                    color: accent,
                  ),
                ),
            ],
          ),
          field('Reflection', (v) => note = v, lines: 2),
          select('Interruption', tag, _interruptions, (v) => tag = v),
          gap(10),
          pill('Save reflection', () {
            s.addAll({
              'focusRating': rating,
              'note': note,
              if (tag.isNotEmpty) 'interruptionTag': tag,
            });
            db.changed();
            Navigator.pop(c);
          }),
        ],
      ),
    );
  }
}

class Dial extends CustomPainter {
  final Color color, accent;
  final double progress;
  final String design;
  Dial(this.color, this.accent, this.progress, this.design);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..strokeCap = StrokeCap.round;
    canvas.translate(size.width / 2, size.height / 2);
    if (design == 'orbit' || design == 'simple') {
      final r = size.width * .45;
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * (design == 'simple' ? .005 : .028)
        ..color = color.withValues(alpha: .17);
      canvas.drawCircle(Offset.zero, r, p);
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        -pi / 2,
        2 * pi * progress,
        false,
        p..color = accent,
      );
      canvas.rotate(2 * pi * progress);
      canvas.drawCircle(
        Offset(0, -r),
        size.width * .018,
        p..style = PaintingStyle.fill,
      );
      return;
    }
    for (int i = 0; i < 60; i++) {
      p.color = i / 60 < progress
          ? accent
          : color.withValues(alpha: i % 5 == 0 ? 1 : .65);
      if (design == 'dots') {
        canvas.drawCircle(
          Offset(0, -size.height * .46),
          size.width * (i % 5 == 0 ? .013 : .006),
          p,
        );
        canvas.rotate(pi / 30);
        continue;
      }
      p.strokeWidth = size.width * (i % 5 == 0 ? .010 : .0055);
      canvas.drawLine(
        Offset(0, -size.height * .477),
        Offset(0, -size.height * (i % 5 == 0 ? .413 : .447)),
        p,
      );
      canvas.rotate(pi / 30);
    }
    canvas.rotate(2 * pi * progress);
    canvas.drawCircle(
      Offset(0, -size.height * (design == 'dots' ? .46 : .474)),
      size.width * .02,
      p..color = accent,
    );
  }

  @override
  bool shouldRepaint(Dial old) =>
      old.progress != progress ||
      old.color != color ||
      old.design != design ||
      old.accent != accent;
}

class Boat extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 110, s.height / 40);
    final path = Path()
      ..moveTo(3, 3)
      ..quadraticBezierTo(55, 18, 107, 3)
      ..lineTo(96, 22)
      ..quadraticBezierTo(54, 26, 15, 22)
      ..close();
    c.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffec7b27), Color(0xff8d3812), Color(0xff391b12)],
        ).createShader(const Rect.fromLTWH(0, 3, 100, 20)),
    );
    c.drawPath(
      Path()
        ..moveTo(5, 5)
        ..quadraticBezierTo(55, 22, 105, 5),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xfff99c46)
        ..strokeWidth = 2,
    );
    for (int i = 0; i < 4; i++) {
      c.drawLine(
        Offset(12 + i * 7, 26 + i * 3),
        Offset(102 - i * 8, 26 + i * 3),
        Paint()
          ..color = const Color(0x995a310e)
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(Boat old) => false;
}
