// Bake detailed static silhouettes once. The runtime shader supplies light,
// sky, atmospheric movement, lens distortion and water.
import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

late Canvas c;
late Random rnd;
double rand(double n) => rnd.nextDouble() * n;
Color col(int v) => Color(v <= 0xffffff ? 0xff000000 | v : v);
Paint p(int v) => Paint()..color = col(v);
void ellipse(double x, double y, double w, double h, int v) => c.drawOval(
  Rect.fromCenter(center: Offset(x, y), width: w, height: h),
  p(v),
);
void rect(double x, double y, double w, double h, int v) =>
    c.drawRect(Rect.fromLTWH(x, y, w, h), p(v));
void line(double x, double y, double a, double b, double size, int v) =>
    c.drawLine(
      Offset(x, y),
      Offset(a, b),
      p(v)
        ..strokeWidth = size
        ..strokeCap = StrokeCap.round,
    );
void poly(List<double> xy, int v) {
  final path = Path()..moveTo(xy[0], xy[1]);
  for (int i = 2; i < xy.length; i += 2) {
    path.lineTo(xy[i], xy[i + 1]);
  }
  c.drawPath(path..close(), p(v));
}

void band(double y, double end, int a, int b) {
  c.drawRect(
    Rect.fromLTRB(0, y, 420, end),
    Paint()
      ..shader = Gradient.linear(Offset(0, y), Offset(0, end), [
        col(a),
        col(b),
      ]),
  );
}

void hills(double base, double amplitude, double phase, int v) {
  final path = Path()..moveTo(0, 806);
  for (int x = 0; x <= 420; x++) {
    path.lineTo(
      x.toDouble(),
      base +
          amplitude *
              (.7 * sin(x * .021 + phase) + .2 * sin(x * .059 + phase)) +
          rand(2),
    );
  }
  c.drawPath(
    path
      ..lineTo(420, 806)
      ..close(),
    p(v),
  );
}

void pineTree(double x, double y, double h, int v, {bool snow = false}) {
  c.save();
  c.translate(x, y);
  c.scale(h / 100);
  line(0, 0, 0, -99, 2, v);
  for (int i = 0; i < 15; i++) {
    final a = i * 5.5 - 96, r = 2.2 + i * 1.18 + rand(3);
    for (final side in [-1, 1]) {
      final dx = side * r;
      poly([
        0,
        a - 5,
        dx * .62,
        a + 6,
        dx,
        a + 11 + rand(3),
        dx * .38,
        a + 11,
        dx * .55,
        a + 13,
        0,
        a + 14,
      ], v);
      if (snow && i % 2 == 0)
        poly([
          0,
          a - 3,
          dx * .85,
          a + 9,
          dx * .36,
          a + 7,
          0,
          a + 4,
        ], 0xa1ecf6ff);
    }
  }
  c.restore();
}

void snow() {
  hills(408, 52, 4, 0xbca8c7da);
  void peak(double x, double y, double w, double h, int rock, int light) {
    c.save();
    c.translate(x, y);
    c.scale(w / 100, h / 100);
    final ridge = <double>[-115, 100];
    for (int k = -100; k <= 100; k += 4) {
      final a = k.toDouble(),
          b = a.abs() * .82 + (k == 0 ? 0 : rand(7)) + sin(k * .3) * 2;
      ridge.addAll([a, b]);
    }
    poly([...ridge, 115, 100], rock);
    for (int i = 2; i < ridge.length - 2; i += 2) {
      final a = ridge[i],
          b = ridge[i + 1],
          x2 = ridge[i + 2],
          y2 = ridge[i + 3];
      final end = a + rand(29) - 19;
      poly([a, b, x2, y2, end, 98], a < 0 ? 0x73d9edfc : 0x40335376);
      final depth = (1 - a.abs() / 105) * (8 + rand(44));
      poly([
        a,
        b,
        x2,
        y2,
        end * .5 + a * .5,
        b + depth,
        a - 4,
        b + depth * .4,
      ], a < 0 ? light : 0xc0e9f1fb);
    }
    c.restore();
  }

  band(512, 806, 0x7d9db7, 0xdfeff6);
  peak(356, 330, 210, 231, 0x6f8da9, 0xfff6ee);
  peak(82, 355, 216, 215, 0x536f8e, 0xe7f4fb);
  peak(226, 421, 190, 153, 0x7894ad, 0xffefe2);
  hills(534, 37, .7, 0x618698);
  for (int i = 0; i < 165; i++) {
    final x = rand(420);
    pineTree(x, 565 + 16 * sin(x * .033), 18 + rand(36), 0x365769);
  }
  hills(559, 36, .8, 0xd9eef6);
  hills(584, 22, 4.2, 0x9bb9ce);
  for (int i = 0; i < 42; i++) {
    final x = rand(420);
    pineTree(
      x,
      622 - 25 * sin(x * .02 + 1),
      44 + rand(63),
      0x1a4253,
      snow: true,
    );
  }
  hills(622, 31, 2, 0xe7f6ff);
  hills(668, 52, 1, 0xc3dfea);
  for (final x in [0.0, 27.0, 387.0, 420.0]) {
    pineTree(x, 750, 225 + rand(95), 0x123349, snow: true);
  }
  hills(750, 66, 2.5, 0x87acc2);
}

void garden() {
  hills(422, 44, .9, 0xa7a1ad99);
  hills(471, 51, 3, 0x799488);
  hills(500, 43, 1, 0x376b61);
  band(535, 806, 0x639992, 0x18454b);
  for (int i = 0; i < 40; i++) {
    final x = rand(420);
    ellipse(x, 532 + rand(8), rand(36) + 10, 8 + rand(30), 0x224f43);
  }
  // Temple, layered eaves, carved rails and finial.
  c.save();
  c.translate(342, 528);
  rect(-32, -6, 64, 8, 0x233734);
  line(0, -6, 0, -154, 2, 0x403630);
  for (int i = 0; i < 6; i++)
    ellipse(0, -134 - i * 3.0, 8 - i * .8, 2, 0x704424);
  for (int i = 0; i < 4; i++) {
    c.save();
    c.translate(0, -i * 30.0);
    c.scale(1 - i * .105);
    rect(-24, -26, 48, 26, 0x993e25);
    for (int a = -2; a <= 2; a++) {
      rect(a * 8.0 - 3, -20, 6, 14, 0xffcf86);
      line(a * 8.0, -20, a * 8.0, -6, 1, 0x7b3527);
    }
    rect(-28, -3, 56, 3, 0x49261c);
    final roof = Path()
      ..moveTo(-46, -35)
      ..quadraticBezierTo(-29, -26, 0, -56)
      ..quadraticBezierTo(29, -26, 46, -35)
      ..quadraticBezierTo(33, -18, 0, -21)
      ..quadraticBezierTo(-33, -18, -46, -35);
    c.drawPath(roof, p(0x142e30));
    c.drawPath(
      roof,
      p(0xd7924a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9,
    );
    for (int k = -4; k <= 4; k++) {
      line(k * 3.0, -46 + k.abs() * 2, k * 8.0, -24, 1, 0x66567670);
    }
    c.restore();
  }
  c.restore();
  // Footbridge over the water.
  double arc(double x) => 508 + pow((x - 146) / 99, 2) * 39;
  for (int x = 20; x < 277; x += 2) {
    final a = x.toDouble();
    line(a, arc(a), a + 2, arc(a + 2), 10, 0x5b2c25);
    line(a, arc(a) - 3, a + 2, arc(a + 2) - 3, 4, 0xf36a32);
    line(a, arc(a) - 17, a + 2, arc(a + 2) - 17, 3, 0xb83520);
    if (x % 12 == 0) line(a, arc(a), a, arc(a) - 19, 2, 0xa63621);
  }
  for (int i = 0; i < 60; i++) {
    final x = rand(420);
    if (x > 60 && x < 245) continue;
    ellipse(
      x,
      545 + rand(15),
      14 + rand(37),
      6 + rand(27),
      [0x203c33, 0x3d6242, 0x5c783f][i % 3],
    );
  }
  for (int i = 0; i < 47; i++) {
    final x = rand(420), y = 575 + rand(222);
    ellipse(x, y, 8 + rand(28), 4 + rand(6), 0x90578454);
    if (i % 4 == 0) ellipse(x, y - 4, 10, 6, 0xffc5bc);
  }
  // A curved trunk and overlapping sprays of blossoms.
  void branch(
    double x,
    double y,
    double angle,
    double len,
    double thick,
    int depth,
  ) {
    final xx = x + len * cos(angle), yy = y + len * sin(angle);
    line(x, y, xx, yy, thick, 0x462e2a);
    if (depth == 0) {
      for (int i = 0; i < 50; i++) {
        final a = rand(2 * pi), r = rand(25);
        ellipse(
          xx + cos(a) * r,
          yy + sin(a) * r * .65,
          3 + rand(10),
          3 + rand(7),
          [0xdcde777b, 0xeffdaba9, 0xeaffccd0, 0xedfff0de][i ~/ 13],
        );
      }
    } else {
      branch(
        xx,
        yy,
        angle - .34 - rand(.25),
        len * .76,
        thick * .69,
        depth - 1,
      );
      branch(
        xx,
        yy,
        angle + .29 + rand(.32),
        len * .81,
        thick * .72,
        depth - 1,
      );
    }
  }

  branch(-42, 628, -1.15, 102, 31, 5);
  branch(455, 502, -2, 55, 16, 4);
}

void ocean() {
  band(483, 806, 0x196589, 0x5dd3c0);
  band(548, 806, 0x278da5, 0x79e1c6);
  for (int i = 0; i < 1500; i++) {
    final x = rand(420), y = 484 + rand(320);
    line(
      x,
      y,
      x + rand(23),
      y,
      .15 + rand(1.2),
      i % 2 == 0 ? 0x4dfff5d4 : 0x36164e7b,
    );
  }
  poly([0, 457, 26, 466, 43, 454, 82, 472, 135, 483, 0, 483], 0x738d93);
  // White lighthouse with coral lens room.
  c.save();
  c.translate(353, 517);
  poly([-15, 0, -8, -79, 8, -79, 15, 0], 0xfff8dd);
  poly([1, -79, 8, -79, 15, 0, 1, 0], 0xb2c6c4);
  for (final y in [22.0, 45.0, 68.0]) {
    final a = 14 - y * .08;
    poly([-a, -y, a, -y, a - 1, -y - 11, 1 - a, -y - 11], 0xbc4734);
    rect(-3, -y - 10, 4, 7, 0x253b43);
  }
  rect(-14, -83, 28, 5, 0x12394b);
  rect(-8, -98, 16, 15, 0xffce66);
  for (int i = -2; i <= 2; i++) line(i * 4.0, -98, i * 4.0, -83, 1, 0x364450);
  poly([-13, -98, 0, -110, 13, -98], 0xb73b2b);
  line(0, -113, 0, -107, 2, 0x203744);
  c.restore();
  poly([235, 535, 308, 513, 361, 504, 420, 479, 420, 534], 0x273f4c);
  for (int i = 0; i < 50; i++) {
    final x = 250 + rand(191);
    ellipse(
      x,
      534 - (x - 250) * .11 + rand(9),
      8 + rand(29),
      6 + rand(14),
      i % 2 == 0 ? 0x2b4552 : 0x385c62,
    );
  }
  for (int j = 0; j < 3; j++) {
    final y = 709 + j * 14.0;
    c.drawPath(
      Path()
        ..moveTo(0, y - 12)
        ..cubicTo(151, y - 69, 286, y + 77, 420, y - 30)
        ..lineTo(420, 806)
        ..lineTo(0, 806)
        ..close(),
      p([0x80c4ffea, 0xd7f0fff3, 0xffedd1a0][j]),
    );
  }
  for (final side in [0, 1]) {
    c.save();
    if (side == 1) {
      c.translate(420, 118);
      c.scale(-.52, .65);
    }
    final trunk = Path()
      ..moveTo(-12, 796)
      ..quadraticBezierTo(53, 637, 37, 522);
    c.drawPath(
      trunk,
      p(0x203f3e)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );
    for (int k = 0; k < 10; k++) {
      c.save();
      c.translate(37, 522);
      c.rotate(-2.7 + .53 * k);
      final length = 80 + rand(51);
      for (double x = 0; x < length; x += 2.6) {
        final a = x / length, y = 49 * a * a - 22 * a, r = sin(a * pi) * 19;
        for (final d in [-1, 1]) {
          poly([
            x,
            y,
            x + 4,
            y + 1,
            x + 10,
            d * r + y + rand(7),
          ], k % 2 == 0 ? 0x164842 : 0x256557);
        }
      }
      c.restore();
    }
    c.restore();
  }
}

void space() {
  c.save();
  c.translate(231, 491);
  c.rotate(-.28);
  void rings(bool back) {
    c.save();
    c.clipRect(Rect.fromLTRB(-215, back ? -62 : 0, 215, back ? 0 : 62));
    for (int i = 0; i < 82; i++) {
      final r = 121 + i * .82;
      if (i > 58 && i < 64) continue;
      c.drawOval(
        Rect.fromLTRB(-r, -r * .215, r, r * .215),
        p([0xbde0b0a1, 0x87fde4bc, 0x8ca1a1dc, 0xecd48c8a][i % 4])
          ..style = PaintingStyle.stroke
          ..strokeWidth = .74,
      );
    }
    c.restore();
  }

  rings(true);
  c.save();
  c.clipPath(Path()..addOval(const Rect.fromLTRB(-88, -88, 88, 88)));
  rect(-90, -90, 180, 180, 0xf1bb8c);
  for (int j = -90; j < 90; j++) {
    final y = j.toDouble();
    c.drawPath(
      Path()
        ..moveTo(-90, y)
        ..quadraticBezierTo(-12, y + 20 + 4 * sin(j * .1), 91, y - 1),
      p(
          [
            0x65fff2ce,
            0x9ee48159,
            0x74b4576d,
            0x82f8b79b,
          ][(sin(j * .24) * 1.5 + 1.6).toInt()],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
  c.drawCircle(
    Offset.zero,
    90,
    Paint()
      ..shader = Gradient.radial(
        const Offset(-51, -47),
        147,
        [col(0x10fffbd7), col(0x43e27181), col(0xef241b54), col(0xff101933)],
        [0, .51, .9, 1],
      ),
  );
  c.restore();
  rings(false);
  c.restore();
  for (final a in [
    (59.0, 407.0, 17.0),
    (369.0, 365.0, 26.0),
    (336.0, 556.0, 10.0),
  ]) {
    c.drawCircle(
      Offset(a.$1, a.$2),
      a.$3,
      Paint()
        ..shader = Gradient.radial(
          Offset(a.$1 - a.$3 * .6, a.$2 - a.$3 * .5),
          a.$3 * 1.5,
          [col(0xe7e4ff), col(0x8578bc), col(0x1c1f49)],
          const [0, .56, 1],
        ),
    );
  }
  hills(648, 51, .3, 0x6b568c);
  hills(689, 79, 4.7, 0x393862);
  hills(746, 67, 4, 0x1a1e42);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  for (final e in {
    'garden': garden,
    'snow': snow,
    'ocean': ocean,
    'space': space,
  }.entries) {
    final recorder = PictureRecorder();
    c = Canvas(recorder)..scale(2);
    rnd = Random(762);
    e.value();
    final pic = recorder.endRecording();
    final img = await pic.toImage(840, 1612);
    final bytes = await img.toByteData(format: ImageByteFormat.png);
    await File('assets/${e.key}.png').writeAsBytes(bytes!.buffer.asUint8List());
    img.dispose();
    pic.dispose();
  }
  exit(0);
}
