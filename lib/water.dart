part of 'main.dart';

// Device wall time is sampled once a minute. Blend the lighting channels,
// not the hour itself, so 23:59 -> 00:00 and time-zone jumps remain safe.
double skyTime(DateTime date) => date.hour + date.minute / 60;

double _smooth(double v, double a, double b) {
  final x = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

class Daylight {
  final double hour;
  Daylight(this.hour);
  double _blend(int at) => _smooth(hour, at - .5, at + .5);
  late final double morning = 1 - _blend(12);
  late final double sunset = _blend(17);
  late final double midnight = 1 - _blend(6) + _blend(19);
  bool get dark => hour < 6 || hour >= 19;
  String get name => dark
      ? 'Night'
      : hour < 12
      ? 'Morning'
      : hour < 17
      ? 'Afternoon'
      : 'Sunset';

  Color tone(int dawn, int noon, int dusk, int night) {
    final day = Color.lerp(Color(noon), Color(dawn), morning);
    final warm = Color.lerp(day, Color(dusk), sunset);
    // Keep glass a little lighter on the day side of twilight, and darker
    // on the night side so the foreground remains legible at the crossover.
    final glassNight = _smooth(midnight, .17, .83);
    final tint = Color.lerp(warm, Color(night), glassNight)!;
    final twilight = 4 * glassNight * (1 - glassNight);
    return Color.lerp(
      tint,
      hour < 12 ? const Color(0xffae849c) : const Color(0xff885b87),
      .38 * twilight,
    )!;
  }

  late final Color glass = tone(0xffffe6bd, 0xffc7eefb, 0xffffb999, 0xff1c3659);
  late final Color paper = tone(0xffffefd8, 0xffeaf7fb, 0xffffe1d3, 0xff0b2035);
  late final Color sheet = tone(0xfffff1da, 0xffedfaff, 0xffffe9dc, 0xff152c47);
  late final List<Color> backdrop = [
    tone(0xffffdfb6, 0xffc2e8fc, 0xffffbc9f, 0xff233f61),
    paper,
    tone(0xffe5eddb, 0xffc1e5e4, 0xffedc3c3, 0xff142e49),
  ];

  List<double> sky(double center) {
    final track = ((hour - 6) / 12.5).clamp(0.0, 1.0);
    return [
      ui.lerpDouble(359 - 267 * _smooth(track, 0, 1), 361, midnight)!,
      375 - 184 * sin(pi * track) + 100 * midnight,
      sunset,
      midnight,
      center,
      morning,
    ];
  }
}

class Scenery {
  static final _shader = ui.FragmentProgram.fromAsset(
    'shaders/lake.frag',
  ).then<ui.FragmentProgram?>((v) => v, onError: (Object _) => null);
  static void warmUp() {
    unawaited(_shader.then<void>((_) {}));
  }

  ui.FragmentProgram? program;
  ui.Image? lake, clouds;
  bool disposed = false;
  String requested = 'lake', current = 'lake';
  Future<void> select(String name) async {
    requested = name;
    ui.Image fresh;
    try {
      final base = const {'aurora': 'snow', 'lantern': 'garden'}[name] ?? name;
      fresh = await read(base == 'lake' ? 'lake.webp' : '$base.png');
    } catch (e) {
      if (disposed || requested != name) return;
      fresh = await read('lake.webp');
      if (requested != name || disposed) {
        fresh.dispose();
        return;
      }
      name = 'lake';
      requested = name;
    }
    if (disposed || requested != name) {
      fresh.dispose();
      return;
    }
    final old = lake;
    lake = fresh;
    current = name;
    if (old != null)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        old.dispose();
      });
  }

  Future<ui.Image> read(String file) async {
    final bytes = await rootBundle.load('assets/$file');
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  Future<void> load(String name) async {
    try {
      await Future.wait([
        _shader.then((p) => program = p),
        select(name),
        read('clouds.webp').then((img) => clouds = img),
      ]);
    } catch (e) {
      program = null;
      debugPrint('Lake fallback: $e');
    }
    if (disposed) dispose();
  }

  void dispose() {
    disposed = true;
    lake?.dispose();
    clouds?.dispose();
    lake = clouds = null;
  }
}

class LakeView extends StatefulWidget {
  final Scenery art;
  final double phase, center, diameter;
  final bool moving;
  final String quality, weather;
  final Duration glide;
  final ValueNotifier<Offset?> touch;
  const LakeView(
    this.art,
    this.phase,
    this.center,
    this.diameter,
    this.moving,
    this.glide,
    this.touch, {
    required this.quality,
    required this.weather,
    super.key,
  });
  @override
  State<LakeView> createState() => _LakeViewState();
}

class _LakeViewState extends State<LakeView> with TickerProviderStateMixin {
  late final flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3600),
  );
  late final wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 790),
    value: 1,
  );
  late final transition = AnimationController(vsync: this, value: 1);
  final elapsed = ValueNotifier<double>(0);
  ui.FragmentShader? shader;
  ui.Image? bound;
  late List<double> from, to;
  final climate = _WeatherLayer();
  bool get light =>
      widget.quality == 'save' || widget.quality == 'auto' && cadence < 30;
  int get rate => widget.quality == 'save'
      ? 15
      : widget.quality == 'full'
      ? 30
      : cadence;
  List<double> target() {
    final weather = widget.weather;
    return [
      ...Daylight(widget.phase).sky(widget.center),
      weather == 'rain' || weather == 'storm' ? 1.0 : 0.0,
      weather == 'snow' ? 1.0 : 0.0,
      weather == 'fog' ? 1.0 : 0.0,
      weather == 'storm' ? 1.0 : 0.0,
      ['clouds', 'rain', 'storm'].contains(weather) ? 1.0 : 0.0,
    ];
  }

  List<double> current() => transition.isCompleted
      ? to
      : List.generate(
          to.length,
          (i) =>
              ui.lerpDouble(from[i], to[i], ease.transform(transition.value))!,
        );
  int cadence = 30, good = 0, slow = 0;

  void measure(List<ui.FrameTiming> samples) {
    if (!mounted || !widget.moving || widget.quality != 'auto') return;
    for (final sample in samples) {
      final cost = max(
        sample.buildDuration.inMicroseconds,
        sample.rasterDuration.inMicroseconds,
      );
      if (cost > 20000) {
        slow++;
        good = 0;
      } else if (cost < 13000) {
        good++;
        slow = 0;
      }
      if (slow >= 8) {
        cadence = 20;
        slow = 0;
      }
      if (good >= 90) {
        cadence = 30;
        good = 0;
      }
    }
  }

  void pulse() {
    if (widget.touch.value != null && widget.glide != Duration.zero)
      wave.forward(from: 0);
  }

  void motion() {
    if (widget.moving && !flow.isAnimating) {
      flow.repeat();
    }
    if (!widget.moving && flow.isAnimating) flow.stop();
  }

  @override
  void initState() {
    super.initState();
    from = to = target();
    WidgetsBinding.instance.addTimingsCallback(measure);
    widget.touch.addListener(pulse);
    flow.addListener(() {
      final t = flow.value * 3600;
      // Throttle only the scenery. Gestures and navigation stay at display rate.
      if ((t * rate).floor() != (elapsed.value * rate).floor())
        elapsed.value = t;
    });
    motion();
  }

  @override
  void didUpdateWidget(LakeView old) {
    super.didUpdateWidget(old);
    if (old.phase != widget.phase ||
        old.center != widget.center ||
        old.weather != widget.weather) {
      from = current();
      to = target();
      transition.duration = old.center == widget.center
          ? widget.glide * 2.5
          : widget.glide;
      transition.forward(from: 0);
    }
    motion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(measure);
    widget.touch.removeListener(pulse);
    flow.dispose();
    wave.dispose();
    transition.dispose();
    elapsed.dispose();
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    if (bound != art.lake &&
        art.program != null &&
        art.lake != null &&
        art.clouds != null) {
      bound = art.lake;
      shader?.dispose();
      shader = art.program!.fragmentShader()
        ..setImageSampler(0, art.lake!)
        ..setImageSampler(1, art.clouds!);
    }
    return RepaintBoundary(
      child: CustomPaint(painter: _Landscape(this), willChange: widget.moving),
    );
  }
}

class _Landscape extends CustomPainter {
  final _LakeViewState state;
  _Landscape(this.state)
    : super(
        repaint: Listenable.merge([
          state.elapsed,
          state.transition,
          state.wave,
        ]),
      );
  @override
  bool shouldRepaint(_Landscape old) => true;
  @override
  void paint(Canvas c, Size size) {
    final w = state.widget, sky = state.current(), sh = state.shader;
    final t = state.elapsed.value,
        n = sky[3],
        tap = w.touch.value ?? Offset.zero;
    final area = Offset.zero & size;
    final kind = scenes.keys.toList().indexOf(w.art.current);
    if (sh != null) {
      final floats = [
        size.width,
        size.height,
        size.width / 2,
        sky[4],
        w.diameter / 2,
        ...sky.take(4),
        t,
        385 - 385 * cos(t * .077 + .78),
        1 - state.wave.value,
        1.65 * state.wave.value,
        tap.dx,
        tap.dy,
        kind.toDouble(),
        sky[5],
        sky[10],
      ];
      for (int i = 0; i < floats.length; i++) {
        sh.setFloat(i, floats[i]);
      }
      c.drawRect(area, Paint()..shader = sh);
    } else if (w.art.lake != null) {
      final img = w.art.lake!;
      c.drawColor(Color.lerp(paper, blue, n)!, BlendMode.srcOver);
      final width = kind == 0 ? img.width * .5 : img.width.toDouble();
      final src = Rect.fromLTWH(0, 0, width, img.height.toDouble());
      c.drawImageRect(img, src, area, Paint());
      if (kind == 0 && n > 0) {
        c.drawImageRect(
          img,
          src.shift(Offset(width, 0)),
          area,
          Paint()..color = Colors.white.withValues(alpha: n),
        );
      } else if (kind != 0 && n > 0) {
        c.drawColor(blue.withValues(alpha: n * .63), BlendMode.srcOver);
      }
      c.drawColor(
        const Color(0xffffb54f).withValues(alpha: sky[5] * (1 - n) * .17),
        BlendMode.srcOver,
      );
      c.drawColor(
        const Color(0xffeb6539).withValues(alpha: sky[2] * (1 - n) * .28),
        BlendMode.srcOver,
      );
    }
    if (state.wave.isAnimating) {
      final v = state.wave.value;
      c.save();
      c.clipPath(
        Path()..addOval(
          Rect.fromCircle(
            center: Offset(size.width / 2, sky[4]),
            radius: w.diameter / 2,
          ),
        ),
      );
      c.drawCircle(
        tap,
        w.diameter * .56 * ease.transform(v),
        Paint()
          ..color = Colors.white.withValues(alpha: .88 * (1 - v))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      c.restore();
    }
    c.save();
    c.clipRect(area);
    c.scale(size.width / 420, size.height / 806);
    final paint = Paint();
    if (n > .05 || kind == 4) {
      for (int i = 0; i < (state.light ? 54 : 145); i++) {
        final x = (i * 137 % 419).toDouble(), y = (i * i * 17 + i * 51) % 420.0;
        paint.color = milk.withValues(
          alpha: (kind == 4 ? 1 : n) * (.45 + .32 * sin(3 * t + i)),
        );
        c.drawCircle(Offset(x, y), i % 7 == 0 ? 1 : .54, paint);
      }
    }
    if (kind > 0) {
      if (kind == 5 || kind == 6) lights(c, kind, t);
      animateScene(
        c,
        kind == 5
            ? 2
            : kind == 6
            ? 1
            : kind,
        t,
        n,
      );
      state.climate.paint(c, t, sky, state.light, w.moving);
      c.restore();
      return;
    }
    paint.strokeCap = StrokeCap.round;
    for (int i = 0; i < (state.light ? 58 : 160); i++) {
      final a = (i * 113) % 419.0, b = ((i * 47) % 167) / 167;
      final y = 566 + b * b * 215, x = a + sin(t * 1.8 + i) * 4;
      if (x < 83 + (y - 566) * .48) continue;
      final k = .5 + .5 * sin(t * 2.8 + i * 2.1), strength = k * k * k * k;
      if (strength < .1) continue;
      paint.color = milk.withValues(
        alpha: strength * (.24 + .65 * exp(-pow((x - sky[0]) / 48, 2))),
      );
      paint.strokeWidth = .7 + b * .6;
      final length = (i % 10 + 2) * strength;
      c.drawLine(Offset(x - length, y), Offset(x + length, y), paint);
    }
    c.save();
    c.translate(275 + 57 * cos(t * .092), 590 + 1.25 * sin(t * 2.45));
    c.rotate(.035 * sin(t * 2.45 + .2));
    c.translate(-32, -6);
    Boat().paint(c, const Size(64, 23));
    c.restore();
    paint
      ..style = PaintingStyle.stroke
      ..color = const Color(0xd31f2c2b)
      ..strokeWidth = 1.4;
    for (final (a, b, k) in [
      (0, 0, 1.0),
      (-37, -10, .84),
      (-68, 6, .59),
      (-24, 16, .62),
      (-99, -12, .53),
    ]) {
      final x = -55 + 46 * (t % 14) + a,
          y = 478 - 20 * sin(t * .73) + b + 4 * sin(t * 1.6 + k * 7);
      final wing = y - 6 * k * sin(t * 7 + a);
      c.drawPath(
        Path()
          ..moveTo(x - 9 * k, wing)
          ..quadraticBezierTo(x - 4 * k, y - 4 * k, x, y)
          ..quadraticBezierTo(x + 4 * k, y - 4 * k, x + 9 * k, wing),
        paint,
      );
    }
    state.climate.paint(c, t, sky, state.light, w.moving);
    c.restore();
  }
}
