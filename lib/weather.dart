part of 'main.dart';

// All distances here are expressed in the same 420 x 806 coordinate space
// as the baked terrain. Each scene draws just its moving foreground.
void animateScene(Canvas c, int scene, double time, double night) {
  final paint = Paint()..strokeCap = StrokeCap.round;
  void dot(double x, double y, double r, Color color) {
    paint
      ..color = color
      ..style = PaintingStyle.fill;
    c.drawCircle(Offset(x, y), r, paint);
  }

  switch (scene) {
    case 1:
      for (int j = 0; j < 3; j++) {
        final angle = time * .83 + j * 2.4,
            pos = Offset(
              120 + 70 * j + 60 * cos(angle * .39),
              584 + 10 * sin(angle * .8),
            );
        c.save();
        c.translate(pos.dx, pos.dy);
        c.scale(sin(angle * .39) >= 0 ? -1 : 1, 1);
        paint.color = const Color(0xbbffc38e);
        c.drawOval(const Rect.fromLTWH(-10, -3, 21, 6), paint);
        paint.color = const Color(0xdde6552e);
        c.drawOval(const Rect.fromLTWH(2, -3, 7, 6), paint);
        c.drawPath(
          Path()
            ..moveTo(-9, 0)
            ..lineTo(-16, -3 + sin(angle * 5) * 2)
            ..lineTo(-16, 3 + sin(angle * 5) * 2)
            ..close(),
          paint,
        );
        c.restore();
      }
      for (int i = 0; i < 38; i++) {
        final age = (time * (.7 + (i % 7) * .09) + i * 4.21) % 17;
        final x = (i * 61 + age * 13 + 18 * sin(age * .72 + i)) % 440 - 10;
        final y = (age * 39 + i * 73) % 652;
        c.save();
        c.translate(x, y);
        c.rotate(time + i);
        paint.color = Color.lerp(
          const Color(0xc5ff909e),
          const Color(0xdffff0e8),
          i % 5 / 4,
        )!;
        c.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 4 + 2 * sin(time * 1.6 + i),
            height: 2.7,
          ),
          paint,
        );
        c.restore();
      }
      for (int i = 0; i < 5; i++) {
        final f = (time * .43 + i * .21) % 1;
        paint
          ..color = milk.withValues(alpha: .48 * (1 - f))
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9;
        c.drawOval(
          Rect.fromCenter(
            center: Offset(43 + 81.0 * i, 572.0 + (i * 13) % 32),
            width: 44 * f,
            height: 9 * f,
          ),
          paint,
        );
      }
      break;
    case 2:
      break;
    case 3:
      final a = time * .085;
      c.save();
      c.translate(184 + 103 * sin(a), 541 + 2 * sin(time * 2));
      c.rotate(.05 * sin(time * 2));
      paint
        ..color = const Color(0xff593a30)
        ..strokeWidth = 1.3;
      c.drawLine(const Offset(0, -42), const Offset(0, 2), paint);
      paint.color = const Color(0xfffff4d6);
      c.drawPath(
        Path()
          ..moveTo(-2, -41)
          ..quadraticBezierTo(-21, -22, -21, -4)
          ..lineTo(-2, -4)
          ..close(),
        paint,
      );
      paint.color = const Color(0xffe57947);
      c.drawPath(
        Path()
          ..moveTo(2, -35)
          ..lineTo(17, -5)
          ..lineTo(2, -5)
          ..close(),
        paint,
      );
      c.translate(-24, 0);
      Boat().paint(c, const Size(48, 18));
      c.restore();
      for (int i = 0; i < 4; i++) {
        final x = (time * 24 + i * 34) % 540 - 60,
            y = 456 + i * 6 + 7 * sin(time * .55 + i),
            tip = y - 4 * sin(time * 3 + i);
        paint
          ..color = night > .4 ? milk : pine
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        c.drawPath(
          Path()
            ..moveTo(x - 9, tip)
            ..quadraticBezierTo(x - 5, y - 3, x, y)
            ..quadraticBezierTo(x + 5, y - 3, x + 9, tip),
          paint,
        );
      }
      if (night > .35) dot(353, 427, 2.6 + sin(time * 2.1), milk);
      break;
    case 4:
      for (int i = 0; i < 3; i++) {
        final v = (time + i * 4.3) % 13;
        if (v > 1.35) continue;
        final dist = v * 320;
        final tip = Offset(390 - dist, 49 + 121.0 * i + dist * .48);
        final tail = tip + const Offset(84, -40);
        final alpha = sin(v * pi / 1.35);
        c.drawLine(
          tip,
          tail,
          Paint()
            ..strokeWidth = 1.6
            ..shader = ui.Gradient.linear(tip, tail, [
              milk.withValues(alpha: alpha),
              milk.withAlpha(0),
            ]),
        );
        dot(tip.dx, tip.dy, 1.6, milk.withValues(alpha: alpha));
      }
      for (int i = 0; i < 32; i++) {
        final angle = time * .17 + i * 2.4;
        if (sin(angle) < 0) continue;
        final x = 182 * cos(angle), y = 36 * sin(angle);
        dot(
          231 + x * .96 + y * .27,
          491 + y * .96 - x * .27,
          1.1 + i % 3 * .34,
          milk.withValues(alpha: .83 * sin(angle)),
        );
      }
  }
}

void lights(Canvas c, int kind, double t) {
  if (kind != 6) return;
  final p = Paint();
  for (int i = 0; i < 13; i++) {
    final age = (t * .047 + i * .3819) % 1;
    final a = sin(age * pi);
    final x = (i * 137) % 410 + 12 * sin(t * .5 + i);
    final y = 600 - 460 * age;
    final r = 3.0 + i % 4;
    c.save();
    c.translate(x, y);
    p.shader = ui.Gradient.radial(Offset.zero, r * 4, [
      const Color(0xffffb143).withValues(alpha: a * .57),
      const Color(0x00ff7045),
    ]);
    c.drawCircle(Offset.zero, r * 4, p);
    p
      ..shader = null
      ..color = const Color(0xffff873e).withValues(alpha: a);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 2.15),
        Radius.circular(r * .59),
      ),
      p,
    );
    p.color = milk.withValues(alpha: a);
    c.drawCircle(Offset(0, r * .4), r * .42, p);
    c.restore();
  }
  for (int i = 0; i < 42; i++) {
    p.color = milk.withValues(alpha: .45 + .42 * sin(t * 2 + i));
    c.drawCircle(
      Offset(
        i * 91 % 415 + 6 * sin(t + i),
        480 + i * 67 % 130 + 8 * cos(t * .87 + i),
      ),
      1.25,
      p,
    );
  }
}

class _WeatherLayer {
  final streaks = Float32List(136 * 4);
  final sparse = Float32List(48 * 4);
  final pen = Paint()..strokeCap = StrokeCap.round;
  final fork = Path()
    ..moveTo(319, -2)
    ..lineTo(296, 52)
    ..lineTo(312, 48)
    ..lineTo(284, 122)
    ..lineTo(307, 112)
    ..lineTo(277, 187)
    ..lineTo(292, 181)
    ..lineTo(268, 244)
    ..moveTo(284, 122)
    ..lineTo(255, 138)
    ..lineTo(244, 165);

  void paint(Canvas c, double t, List<double> s, bool light, bool animate) {
    final rain = s[6], snow = s[7], fog = s[8], storm = s[9], cover = s[10];
    if (cover > .001) {
      pen
        ..style = PaintingStyle.fill
        ..shader = null
        ..color = const Color(
          0xff273f5a,
        ).withValues(alpha: cover * (.12 + .12 * storm));
      c.drawRect(const Rect.fromLTWH(0, 0, 420, 806), pen);
    }
    if (fog > .001) {
      for (int i = 0; i < (light ? 2 : 4); i++) {
        final x = 210 + 165 * sin(t * (.085 + i * .016) + i * 2.71);
        final y = 315 + 92 * i + 19 * cos(t * .24 + i);
        c.save();
        c.translate(x, y);
        c.scale(1, .27);
        pen
          ..style = PaintingStyle.fill
          ..color = Colors.white
          ..shader = ui.Gradient.radial(Offset.zero, 363, [
            const Color(0xffedf8ff).withValues(alpha: fog * (.50 - .24 * s[3])),
            const Color(0x00e8f6ff),
          ]);
        c.drawCircle(Offset.zero, 363, pen);
        c.restore();
      }
      pen.shader = null;
    }
    if (storm > .001 && animate) {
      // A single slow glow, with no strobe or full-screen flash.
      final age = (t + 8.3) % 11.4;
      if (age < 1.55) {
        final power = storm * pow(sin(pi * age / 1.55), 3).toDouble();
        c.save();
        if ((t + 8.3) ~/ 11.4 % 2 == 1) {
          c.translate(420, 0);
          c.scale(-1, 1);
        }
        pen
          ..style = PaintingStyle.fill
          ..color = Colors.white
          ..shader = ui.Gradient.radial(const Offset(299, 105), 203, [
            const Color(0xffe3e7ff).withValues(alpha: .31 * power),
            Colors.transparent,
          ]);
        c.drawCircle(const Offset(299, 105), 203, pen);
        pen
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..color = Colors.white.withValues(alpha: power * .88);
        c.drawPath(fork, pen);
        c.restore();
      }
    }
    if (snow > .001) {
      pen
        ..style = PaintingStyle.fill
        ..shader = null;
      for (int i = 0; i < (light ? 43 : 120); i++) {
        final z = (i * 17 % 23) / 23.0;
        final x =
            ((i * 157 + t * (5 + z * 9) + 13 * sin(t * .64 + i)) % 444) - 12;
        final y = (i * 317 + t * (21 + 31 * z)) % 822 - 8;
        pen.color = Colors.white.withValues(alpha: (.46 + .51 * z) * snow);
        c.drawCircle(Offset(x, y), .65 + 1.82 * z, pen);
      }
    }
    if (rain < .001) return;
    final points = light ? sparse : streaks;
    final wind = .13 + .07 * storm + .05 * sin(t * .83);
    for (int i = 0; i < points.length; i += 4) {
      final z = (i * 23 % 37) / 37;
      final y = (i * 82.7 + t * (281 + 363 * z + 84 * storm)) % 848 - 26;
      final x = (i * 37.1 - y * wind) % 448 - 9;
      final length = 8 + 15 * z;
      points[i] = x;
      points[i + 1] = y;
      points[i + 2] = x - length * wind;
      points[i + 3] = y + length;
    }
    pen
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.12
      ..color = const Color(0xffdaedff).withValues(alpha: .48 * rain);
    c.drawRawPoints(ui.PointMode.lines, points, pen);
    for (int i = 0; i < (light ? 5 : 14); i++) {
      final age = (t * 1.35 + i * .417) % 1;
      pen.color = milk.withValues(alpha: .53 * rain * (1 - age));
      c.drawOval(
        Rect.fromCenter(
          center: Offset(15 + i * 93 % 390.0, 565 + i * 57 % 154.0),
          width: 3 + 23 * age,
          height: 1 + 5 * age,
        ),
        pen,
      );
    }
  }
}
