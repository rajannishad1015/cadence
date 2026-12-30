part of 'main.dart';

const _species = [
  'Marigold',
  'Silver pine',
  'Bluebell',
  'Wild rose',
  'Juniper',
  'Sunflower',
];

int _rare(int index) => (index + 1) % 15 == 0
    ? 2
    : (index + 1) % 7 == 0
    ? 1
    : 0;
String _plant(int index) => switch (_rare(index)) {
  1 => 'Golden maple',
  2 => 'Moon blossom',
  _ => _species[index % 6],
};

extension Garden on Lake {
  void plantDetails(D s, int index) {
    sheet(
      _plant(index),
      (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 148 * u, child: Sprout(index, night)),
          heading(title(s)),
          gap(8),
          t(
            DateFormat(
              'EEE, d MMM yyyy · HH:mm',
            ).format(DateTime.parse(s['endedAt']).toLocal()),
            size: 16,
          ),
          gap(6),
          t(
            '${mins(s['durationMinutes'])} · ${db.project(s['projectId'])}',
            size: 17,
            lines: null,
          ),
          if ((s['note'] ?? '').toString().isNotEmpty) ...[
            gap(12),
            t(s['note'].toString(), size: 16, lines: null),
          ],
        ],
      ),
    );
  }

  Widget garden() {
    final completed =
        db.history.where((s) => s['status'] == 'completed').toList()..sort(
          (a, b) => DateTime.parse(
            a['endedAt'],
          ).compareTo(DateTime.parse(b['endedAt'])),
        );
    final count = completed.length;
    final growing = db.focus && db.started != null;
    final plots = max(1, (count + (growing ? 1 : 0) + 5) ~/ 6),
        current = plots - 1 - min(plots - 1, gardenOffset);
    final start = current.toInt() * 6;
    final nowKey = day(nowLocal);
    final today = completed.where((e) => e['dateKey'] == nowKey).length;
    final plot = completed.skip(start).take(6).toList();
    Widget metric(String name, String value) => Expanded(
      child: Column(
        children: [
          t(value, serif: true, weight: 720, size: 28),
          t(name, color: muted, size: 14),
        ],
      ),
    );
    return book([
      top('Focus Garden', []),
      panel(
        Row(
          children: [
            metric('Plants', '$count'),
            metric('Today', '+$today'),
            metric('Focus time', mins(minutes(completed))),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 12 * u),
        child: Glass(
          Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  night ? 'assets/dusk.webp' : 'assets/tasks.webp',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: AnimatedContainer(
                  duration: skyGlide,
                  curve: ease,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        shadeSurface(
                          lighting.glass,
                        ).withValues(alpha: night ? .65 : .72),
                        page.withValues(alpha: night ? .54 : .66),
                      ],
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      icon(
                        Icons.chevron_left_rounded,
                        current > 0
                            ? () {
                                gardenOffset++;
                                refresh();
                              }
                            : null,
                        'Older plot',
                      ),
                      heading('Plot ${current + 1} of $plots'),
                      icon(
                        Icons.chevron_right_rounded,
                        current < plots - 1
                            ? () {
                                gardenOffset--;
                                refresh();
                              }
                            : null,
                        'Newer plot',
                      ),
                    ],
                  ),
                  for (int r = 0; r < 2; r++) ...[
                    Row(
                      children: [
                        for (int i = r * 3; i < r * 3 + 3; i++)
                          Expanded(
                            child: SizedBox(
                              height: 128 * u,
                              child: growing && start + i == count
                                  ? tap(
                                      ListenableBuilder(
                                        listenable: db.seconds,
                                        builder: (_, child) {
                                          final seconds = db.flow
                                              ? db.elapsed
                                              : db.duration(db.mode) -
                                                    db.remaining;
                                          final length = db.flow
                                              ? cfg['focusMinutes'] * 60
                                              : db.duration(db.mode);
                                          final ratio =
                                              (seconds / max(1, length)).clamp(
                                                0.0,
                                                1.0,
                                              );
                                          return RepaintBoundary(
                                            child: CustomPaint(
                                              painter: _Botanical(
                                                count,
                                                night,
                                                .14 + .84 * ratio,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      () => go(0),
                                      label: 'Growing · return to timer',
                                    )
                                  : i >= plot.length
                                  ? CustomPaint(
                                      painter: _Botanical(i, night, 0),
                                    )
                                  : tap(
                                      Sprout(
                                        start + i,
                                        night,
                                        key: ValueKey(
                                          plot[i]['id'] ?? plot[i]['endedAt'],
                                        ),
                                      ),
                                      () => plantDetails(plot[i], start + i),
                                      label:
                                          '${_plant(start + i)} · ${title(plot[i])}',
                                    ),
                            ),
                          ),
                      ],
                    ),
                    Container(
                      height: 6 * u,
                      color: night
                          ? const Color(0xab97b9b7)
                          : const Color(0xa9698b7f),
                    ),
                  ],
                  gap(14),
                  t(
                    growing && current == plots - 1
                        ? '${_plant(count)} · ${db.running ? 'Growing' : 'Paused'}'
                        : count == 0
                        ? 'Your first plant is waiting'
                        : 'Tap a plant to revisit its session',
                    weight: 650,
                    size: 16,
                  ),
                  gap(14),
                ],
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: _Pollinators(
                    dark: night,
                    moving:
                        !economical &&
                        db.foreground &&
                        cfg['livingLake'] &&
                        glide != Duration.zero &&
                        (ModalRoute.isCurrentOf(context) ?? true),
                  ),
                ),
              ),
            ],
          ),
          dark: night,
          radius: 29 * u,
        ),
      ),
      gap(8),
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('Rare trees'),
            gap(7),
            for (final (period, name) in [
              (7, 'Golden maple'),
              (15, 'Moon blossom'),
            ]) ...[
              row(
                name,
                Icons.park_outlined,
                null,
                value:
                    '${count ~/ period - (period == 7 ? count ~/ 105 : 0)} grown',
                detail: 'Every $period sessions',
              ),
              meter(count % period, period),
              gap(7),
            ],
            gap(7),
            heading('How it grows'),
            gap(6),
            t(
              'Watch your sprout grow while you focus. Complete the session to keep it. Every six plants fill a plot. Moon blossom takes priority if both trees are due.',
              size: 16,
              lines: null,
            ),
            gap(10),
            pill(
              db.running ? 'Return to timer' : 'Go to focus',
              () => go(0),
              symbol: Icons.timer_outlined,
            ),
          ],
        ),
      ),
      if (plot.isNotEmpty)
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('In this plot'),
              gap(7),
              for (int i = plot.length - 1; i >= 0; i--)
                row(
                  _plant(start + i),
                  Icons.local_florist_outlined,
                  () => plantDetails(plot[i], start + i),
                  detail: title(plot[i]),
                  value: mins(plot[i]['durationMinutes']),
                ),
            ],
          ),
        ),
    ]);
  }
}

class Sprout extends StatelessWidget {
  final int index;
  final bool night;
  const Sprout(this.index, this.night, {super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      curve: Curves.easeOutCubic,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 960),
      builder: (_, v, child) => CustomPaint(
        painter: _Botanical(index, night, v),
        size: Size.infinite,
      ),
    ),
  );
}

class _Botanical extends CustomPainter {
  final int index;
  final bool dark;
  final double growth;
  _Botanical(this.index, this.dark, this.growth);
  @override
  void paint(Canvas c, Size size) {
    final u = min(size.width / 108, size.height / 130);
    c.translate(size.width / 2, size.height);
    c.scale(u);
    final p = Paint()..isAntiAlias = true;
    void oval(double x, double y, double w, double h, Color color) {
      p
        ..shader = null
        ..color = color
        ..style = PaintingStyle.fill;
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h), p);
    }

    oval(0, -4, 73, 8, const Color(0x44092729));
    final body = Path()
      ..moveTo(-25, -32)
      ..lineTo(-19, -7)
      ..quadraticBezierTo(0, 0, 19, -7)
      ..lineTo(25, -32)
      ..close();
    p.shader = LinearGradient(
      colors: growth == 0
          ? [const Color(0x6b92b2b4), const Color(0x78809b96)]
          : const [Color(0xffa44627), Color(0xfff59e61), Color(0xffbb5734)],
    ).createShader(const Rect.fromLTWH(-26, -32, 52, 28));
    c.drawPath(body, p);
    oval(
      0,
      -32,
      54,
      12,
      growth == 0 ? const Color(0xb4bfd4cf) : const Color(0xffffc28b),
    );
    oval(
      0,
      -32,
      46,
      8,
      growth == 0 ? const Color(0x77536464) : const Color(0xff583729),
    );
    if (growth <= 0) return;
    c.translate(0, -32);
    c.scale(.5 + .5 * growth, growth);
    final stem = dark ? const Color(0xff94cf9d) : const Color(0xff165441);
    final leaf = dark ? const Color(0xffc2e6aa) : const Color(0xff609653);
    void branch(double x, double y, double ex, double ey, double width) {
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = stem;
      c.drawLine(Offset(x, y), Offset(ex, ey), p);
    }

    void frond(double x, double y, double angle, double length, Color color) {
      c.save();
      c.translate(x, y);
      c.rotate(angle);
      p
        ..style = PaintingStyle.fill
        ..color = color;
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-length * .48, -length * .6, 0, -length)
          ..quadraticBezierTo(length * .48, -length * .5, 0, 0),
        p,
      );
      c.restore();
    }

    final rare = _rare(index);
    if (rare > 0) {
      final moon = rare == 2;
      branch(0, 0, -4, -38, 6);
      branch(-4, -38, 5, -72, 4);
      for (final (x, y, r) in [
        (-23.0, -49.0, 17.0),
        (22.0, -53.0, 19.0),
        (-10.0, -67.0, 18.0),
        (8.0, -78.0, 16.0),
        (2.0, -49.0, 14.0),
      ]) {
        branch(-3, -32, x, y, 2.5);
        oval(
          x,
          y,
          r * 2,
          r * 1.7,
          moon ? const Color(0xff7663b3) : const Color(0xffca5a27),
        );
        oval(
          x - 3,
          y - 4,
          r * 1.75,
          r * 1.4,
          moon ? const Color(0xffc9adfc) : const Color(0xffffbc43),
        );
        for (int j = 0; j < 7; j++) {
          final a = j * 2 * pi / 7;
          oval(
            x - 3 + cos(a) * r * .62,
            y - 5 + sin(a) * r * .42,
            4,
            4,
            moon ? milk : const Color(0xffffeb91),
          );
        }
      }
      return;
    }
    final kind = index % 6;
    branch(0, 0, 0, -67, 3.8);
    if (kind == 1 || kind == 4) {
      for (int j = 0; j < 6; j++) {
        final y = -19.0 - j * 10;
        for (final side in [-1, 1]) {
          final len = 34.0 - j * 4;
          if (kind == 1) {
            p
              ..color = side == 1 ? stem : leaf
              ..style = PaintingStyle.fill;
            c.drawPath(
              Path()
                ..moveTo(0, y - 22)
                ..lineTo(side * len, y + 7)
                ..lineTo(0, y + 2)
                ..close(),
              p,
            );
          } else {
            frond(0, y, side * (1.1 - j * .09), len, side == 1 ? stem : leaf);
            if (j.isEven)
              oval(side * len * .56, y - 6, 6, 6, const Color(0xffda8241));
          }
        }
      }
      return;
    }
    for (int k = 0; k < 5; k++)
      frond(
        0,
        -6 - k * 9.0,
        (k.isEven ? 1 : -1) * 1.1,
        34.0 - k * 3,
        k.isEven ? leaf : stem,
      );
    void bloom(double x, double y, double scale) {
      c.save();
      c.translate(x, y);
      c.scale(scale * (growth * 2 - .95).clamp(.01, 1.0));
      final shade = const [
        0xfff37329,
        0xff90a965,
        0xff8889ec,
        0xffed6989,
        0xff79ab6d,
        0xfff3b531,
      ][kind];
      final petals = kind == 5 ? 13 : 8;
      for (int k = 0; k < petals; k++) {
        c.rotate(2 * pi / petals);
        oval(
          0,
          -11,
          kind == 5 ? 8 : 11,
          19,
          k.isEven
              ? Color(shade)
              : Color.lerp(Color(shade), Colors.white, .28)!,
        );
      }
      oval(
        0,
        0,
        16,
        16,
        kind == 5 ? const Color(0xff6a3618) : const Color(0xffffd277),
      );
      c.restore();
    }

    if (kind == 2 || kind == 3) {
      for (final side in [-1.0, 1.0]) {
        branch(0, -23, 22 * side, -52, 2.4);
        bloom(22 * side, -52, .57);
      }
    }
    bloom(
      0,
      -69,
      kind == 5
          ? 1.18
          : kind == 2
          ? .72
          : 1,
    );
  }

  @override
  bool shouldRepaint(_Botanical old) =>
      growth != old.growth || dark != old.dark || index != old.index;
}

class _Pollinators extends StatefulWidget {
  final bool dark, moving;
  const _Pollinators({required this.dark, required this.moving});
  @override
  State<_Pollinators> createState() => _PollinatorsState();
}

class _PollinatorsState extends State<_Pollinators>
    with SingleTickerProviderStateMixin {
  final frame = ValueNotifier<int>(0);
  late final AnimationController loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..addListener(() => frame.value = (loop.value * 24 * 24).floor());
  void sync() {
    if (widget.moving && !loop.isAnimating) loop.repeat();
    if (!widget.moving && loop.isAnimating) loop.stop();
  }

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(_Pollinators old) {
    super.didUpdateWidget(old);
    sync();
  }

  @override
  void dispose() {
    loop.dispose();
    frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _Flights(frame, widget.dark),
      willChange: widget.moving,
    ),
  );
}

class _Flights extends CustomPainter {
  final ValueNotifier<int> frame;
  final bool night;
  _Flights(this.frame, this.night) : super(repaint: frame);
  @override
  void paint(Canvas c, Size size) {
    final t = 2 * pi * frame.value / 576;
    final p = Paint()..isAntiAlias = true;
    final scale = size.width / 392;
    for (int i = 0; i < (night ? 14 : 3); i++) {
      final a = t * (i % 3 + 1) + i * 2.37;
      final x = size.width * (.5 + .412 * cos(a) + .035 * sin(4 * a));
      final y =
          size.height *
          (.48 +
              .22 * sin(2 * a + i) +
              .075 * cos(3 * a + i * 2) +
              .018 * sin(17 * t + i));
      c.save();
      c.translate(x, y);
      c.scale(scale);
      if (night) {
        final pulse = .5 + .5 * sin(t * 9 + 3 * i);
        c.drawCircle(
          Offset.zero,
          6 + 4 * pulse,
          p
            ..color = const Color(
              0xffffdb76,
            ).withValues(alpha: .06 + .1 * pulse),
        );
        c.drawCircle(
          Offset.zero,
          1.4 + pulse,
          p..color = milk.withValues(alpha: .38 + .6 * pulse),
        );
      } else {
        c.rotate(.35 * sin(a * 3));
        final flap = .24 + .76 * (.5 + .5 * sin(t * 108 + i));
        final hue = const [
          Color(0xffea8223),
          Color(0xff2c91ae),
          Color(0xffc15a80),
        ][i];
        for (final side in [-1.0, 1.0]) {
          c.save();
          c.scale(side * flap, 1);
          c.rotate(-.45);
          final wing = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(6, -7, 12, -5)
            ..quadraticBezierTo(12, 3, 0, 1);
          c.drawPath(wing, p..color = hue);
          c.drawOval(
            const Rect.fromLTWH(.3, 1, 7, 6),
            p..color = Color.lerp(hue, milk, .3)!,
          );
          c.drawCircle(const Offset(8, -2), 1.3, p..color = milk);
          c.restore();
        }
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-1, -4, 2, 10),
            const Radius.circular(1),
          ),
          p..color = ink,
        );
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Flights old) => old.night != night || old.frame != frame;
}
