import 'dart:io';
import 'dart:ui' as ui;
import 'package:cadence_lake/main.dart' hide main;
import 'package:cadence_lake/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class MovieBinding extends WidgetsFlutterBinding {
  int frame = 0;
  bool frozen = false;
  @override
  void scheduleFrame() {
    if (!frozen) super.scheduleFrame();
  }

  Future<void> advance() async {
    final next = endOfFrame;
    super.scheduleFrame();
    await next;
  }

  @override
  void handleBeginFrame(Duration? stamp) => super.handleBeginFrame(
    Duration(microseconds: 1000000 + (frame * 1000000 / 24).round()),
  );
}

class Example extends Store {
  @override
  void listen() {}
  @override
  void audio() {}
}

Future<void> main() async {
  final binding = MovieBinding();
  binding.deferFirstFrame();
  final db = Example();
  db.settings.addAll({
    'dynamicTheme': false,
    'soundFollow': false,
    'deepFocus': true,
    'haptics': false,
    'desktopNotifications': false,
    'autoStartBreaks': true,
    'dailyGoalMinutes': 70,
  });
  db.projects = [
    for (final e in ['Study', 'Design'].asMap().entries)
      {
        'id': '${e.key}',
        'name': e.value,
        'weeklyTargetMinutes': 300,
        'archived': false,
      },
  ];
  final names = [
    'Read chapter 1',
    'Sketch wireframes',
    'Review notes',
    'Plan the week',
  ];
  db.tasks = [
    for (int i = 0; i < 4; i++)
      {
        'id': 't$i',
        'title': names[i],
        'completed': i == 3,
        'projectId': '${i % 2}',
        'estimatedPomodoros': [3, 2, 1, 1][i],
        'completedPomodoros': i == 0 ? 1 : 0,
        'priority': 'medium',
      },
  ];
  final today = DateTime(2027, 1, 10, 11);
  db.mix.addAll({'softRain': .32, 'fire': .66, 'thunder': .28});
  for (final e in [25, 12, 15, 18, 16, 14, 15].asMap().entries) {
    final d = DateTime(today.year, today.month, today.day + e.key - 6, 9);
    db.sessions.add({
      'id': 's${e.key}',
      'taskTitle': names[e.key % 4],
      'dateKey': day(d),
      'startedAt': d.toIso8601String(),
      'endedAt': d.add(Duration(minutes: e.value)).toIso8601String(),
      'mode': 'focus',
      'status': 'completed',
      'durationMinutes': e.value,
      'projectId': '${e.key % 2}',
    });
  }
  final frame = GlobalKey(), page = GlobalKey<Lake>();
  final layerTime = ValueNotifier<int>(-31);
  runApp(
    FittedBox(
      child: SizedBox(
        width: 420,
        height: 806,
        child: RepaintBoundary(
          key: frame,
          child: Stack(
            textDirection: TextDirection.ltr,
            fit: StackFit.expand,
            children: [
              MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(fontFamily: 'Lake'),
                home: Home(db, key: page),
              ),
              IgnorePointer(
                child: ValueListenableBuilder<int>(
                  valueListenable: layerTime,
                  builder: (_, n, child) => CustomPaint(painter: Launch(n)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await binding.endOfFrame;
  await Future.delayed(const Duration(milliseconds: 650));
  binding.frozen = true;
  final state = page.currentState!;
  state.presented = false;
  state.refresh();
  state.nowLocal = today;
  final encoder = await Process.start('ffmpeg', [
    '-y',
    '-loglevel',
    'error',
    '-f',
    'rawvideo',
    '-pix_fmt',
    'rgba',
    '-s',
    '630x1209',
    '-framerate',
    '24',
    '-i',
    '-',
    '-vf',
    'pad=630:1210',
    '-c:v',
    'libx264',
    '-preset',
    'veryfast',
    '-threads',
    '3',
    '-crf',
    '16',
    '-pix_fmt',
    'yuv420p',
    '-movflags',
    '+faststart',
    'build/motion9.mp4',
  ]);
  encoder.stderr.listen(stderr.add);
  final layer =
      frame.currentContext!.findRenderObject() as RenderRepaintBoundary;
  ui.Image? shot;
  dynamic bytes;
  void pop() => Navigator.of(state.context).pop();
  for (int n = 0; n < 552; n++) {
    state.nowLocal = today;
    binding.frame = n + 1;
    if (n < 29) layerTime.value = ((n - 16) * 30 / 24).round();
    if (n == 16) {
      state.presented = true;
      state.refresh();
    }
    if (n == 57) {
      db.active = 't0';
      db.start();
      db.remaining = 3;
      db.elapsed = 1497;
      state.zen = true;
      state.refresh();
    }
    if (n == 81 || n == 105) {
      db.remaining--;
      db.elapsed++;
      db.seconds.value++;
    }
    if (n == 129) {
      db.setMode('shortBreak');
      state.refresh();
      final entry = <String, dynamic>{
        ...db.sessions.last,
        'id': 'last',
        'taskTitle': names.first,
        'durationMinutes': 25,
        'projectId': '0',
      };
      db.sessions.insert(0, entry);
      db.changed();
      state.reflection(entry);
    }
    if (n == 192) {
      pop();
      state.go(10);
    }
    if (n == 251) {
      state.go(11);
    }
    if (n == 315) {
      state.go(0);
    }
    if (n == 329) {
      state.audio();
    }
    if (n == 364) state.sleepMenu();
    if (n == 397) {
      pop();
      db.setSleep(30);
    }
    if (n == 423) {
      pop();
      db.setMode('focus');
      db.settings['scene'] = 'aurora';
      state.refresh();
    }
    if (n == 489) {
      db.settings['scene'] = 'lantern';
      state.refresh();
    }
    if (n == 423 || n == 489) {
      for (int k = 0; k < 80 && state.scenery.current != db.scene; k++) {
        await Future.delayed(const Duration(milliseconds: 10));
      }
    }
    final hold =
        (n > 0 && n < 16) ||
        (n > 72 && n < 81) ||
        (n > 88 && n < 105) ||
        (n > 112 && n < 129) ||
        (n >= 173 && n < 192) ||
        (n >= 210 && n < 251) ||
        (n >= 271 && n < 315) ||
        (n >= 343 && n < 364) ||
        (n >= 379 && n < 397) ||
        (n >= 411 && n < 423);
    if (!hold) {
      await binding.advance();
      shot = await layer.toImage(pixelRatio: 1.5);
      final raw = await shot.toByteData(format: ui.ImageByteFormat.rawRgba);
      bytes = raw!.buffer.asUint8List();
      shot.dispose();
    }
    encoder.stdin.add(bytes);
    await encoder.stdin.flush();
    if (n % 24 == 0) print(n);
  }
  await encoder.stdin.close();
  final result = await encoder.exitCode;
  if (result != 0) exit(result);
  exit(0);
}

class Launch extends CustomPainter {
  final int n;
  Launch(this.n);
  @override
  void paint(Canvas c, Size s) {
    if (n >= 10) return;
    double ease(double ms) => const Cubic(
      .22,
      .8,
      .32,
      1,
    ).transform((n * 1000 / 30 / ms).clamp(0, 1));
    final alpha = 1 - ease(330);
    c.saveLayer(
      Offset.zero & s,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
    c.drawColor(paper, BlendMode.src);
    c.translate(s.width / 2, s.height / 2);
    c.scale((1 - .12 * ease(260)) * 288 / 108);
    c.translate(-54, -54);
    c.saveLayer(
      const Rect.fromLTWH(0, 0, 108, 108),
      Paint()..color = Colors.white.withValues(alpha: 1 - ease(260)),
    );
    c.drawCircle(
      const Offset(54, 56),
      35,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(54, 56),
          35,
          const [Color(0x5599633e), Color(0x31a77149), Color(0x00b87149)],
          const [0, .5, 1],
        ),
    );
    c.drawCircle(
      const Offset(54, 54),
      29,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(35, 27),
          const Offset(71, 82),
          const [Colors.white, Color(0xa4fff9ef), Color(0xfff4e5cbb0)],
          const [0, .5, 1],
        ),
    );
    c.drawCircle(
      const Offset(54, 54),
      29,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .65
        ..shader = ui.Gradient.linear(
          const Offset(33, 30),
          const Offset(77, 79),
          const [Colors.white, Color(0x42ffffff), Colors.white],
          const [0, .5, 1],
        ),
    );
    c.translate(34, 34);
    c.scale(.4);
    c.clipPath(
      Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100)),
      doAntiAlias: true,
    );
    final brush = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(28, 0),
        const Offset(70, 100),
        const [Color(0xffff9a49), Color(0xffe65d1c), Color(0xffba340b)],
        const [0, .5, 1],
      );
    for (final (y, h) in [(0, 62), (66, 8), (78, 8), (90, 10)])
      c.drawRect(Rect.fromLTWH(0, y.toDouble(), 100, h.toDouble()), brush);
    c.drawPath(
      Path()
        ..moveTo(5, 47)
        ..quadraticBezierTo(11, 6, 49, 4)
        ..quadraticBezierTo(19, 12, 5, 47),
      Paint()..color = const Color(0x35ffffff),
    );
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(Launch old) => old.n != n;
}
