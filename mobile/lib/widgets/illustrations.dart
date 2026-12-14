import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class GearArt extends StatelessWidget {
  const GearArt({
    super.key,
    required this.icon,
    required this.color,
    this.height = 160,
    this.hero = false,
  });
  final String icon, color;
  final double height;
  final bool hero;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: hero ? null : gearColor(color),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Center(
      child: FittedBox(
        child: SizedBox(
          width: 240,
          height: 162,
          child: CustomPaint(painter: _Kit(icon, hero)),
        ),
      ),
    ),
  );
}

// Rounded mechanical shapes, kept as vectors for all card sizes and screen densities.
class _Kit extends CustomPainter {
  _Kit(this.icon, this.hero);
  final String icon;
  final bool hero;
  static const ink = 0xff182748,
      navy = 0xff304674,
      metal = 0xff607ca9,
      steel = 0xff9cb7dc,
      silver = 0xffc1d6f2,
      cloud = 0xffeef6ff,
      white = 0xffffffff,
      blue = 0xff2959da,
      sky = 0xff65c7ff,
      orange = 0xffff8636,
      peach = 0xffffc05b;
  @override
  bool shouldRepaint(_Kit old) => icon != old.icon || hero != old.hero;
  @override
  void paint(Canvas c, Size size) {
    Paint fill(int color) => Paint()..color = Color(color);
    void line(
      double x,
      double y,
      double x2,
      double y2,
      double width,
      int color,
    ) {
      c.drawLine(
        Offset(x, y),
        Offset(x2, y2),
        fill(color)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void disc(double x, double y, double r, int color) =>
        c.drawCircle(Offset(x, y), r, fill(color));
    void box(
      double x,
      double y,
      double w,
      double h,
      double r,
      int color, [
      int? to,
      bool side = false,
    ]) {
      final rect = Rect.fromLTWH(x, y, w, h);
      final p = fill(color);
      if (to != null) {
        p.shader = LinearGradient(
          colors: [Color(color), Color(to)],
          begin: side ? Alignment.centerLeft : Alignment.topCenter,
          end: side ? Alignment.centerRight : Alignment.bottomCenter,
        ).createShader(rect);
      }
      c.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)), p);
    }

    void stroke(Path path, double width, int color) => c.drawPath(
      path,
      fill(color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void glint(double x, double y, double r, int color) {
      c.drawPath(
        Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x + 1, y - 1, x + r * .8, y)
          ..quadraticBezierTo(x + 1, y + 1, x, y + r)
          ..quadraticBezierTo(x - 1, y + 1, x - r * .8, y)
          ..quadraticBezierTo(x - 1, y - 1, x, y - r),
        fill(color),
      );
    }

    void lens(double x, double y, double r) {
      c.save();
      c.translate(x, y);
      c.scale(r / 32);
      for (final (radius, col) in [
        (32, metal),
        (30, ink),
        (26, navy),
        (23, steel),
        (21, ink),
        (17, blue),
        (13, 0xff163483),
        (9, ink),
      ]) {
        disc(0, 0, radius.toDouble(), col);
      }
      disc(-7, -8, 5, sky);
      disc(-8, -9, 2.8, white);
      disc(8, 5, 3.1, 0xff769efe);
      c.restore();
    }

    c.drawOval(
      const Rect.fromLTWH(45, 130, 150, 11),
      fill(hero ? 0x35203587 : 0x20214277)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    if (hero) {
      c.drawOval(const Rect.fromLTWH(33, 15, 183, 128), fill(0x18ffffff));
      final loop = Path()
        ..moveTo(12, 104)
        ..cubicTo(33, 146, 86, 143, 80, 123)
        ..cubicTo(74, 104, 40, 134, 91, 144)
        ..cubicTo(150, 157, 236, 110, 214, 54);
      stroke(loop, 5, peach);
      glint(184, 26, 14, peach);
      glint(208, 110, 12, white);
      glint(37, 57, 8, white);
      disc(55, 26, 4, peach);
      disc(218, 77, 3, white);
    }
    switch (icon) {
      case 'projector':
        c.save();
        c.translate(120, 81);
        c.rotate(-.09);
        c.translate(-120, -81);
        for (final x in [57.0, 159.0]) {
          box(x, 116, 22, 10, 4, ink);
        }
        box(56, 36, 142, 77, 19, white, silver);
        box(43, 45, 149, 74, 16, silver, steel);
        box(41, 41, 153, 67, 16, white, cloud);
        box(37, 57, 148, 62, 15, white, silver);
        box(38, 61, 145, 53, 13, cloud, white);
        for (var i = 0; i < 8; i++) {
          final x = 50.0 + i * 5.4;
          box(x, 75, 3.1, 26, 2, metal, navy);
        }
        box(100, 79, 10, 4, 2, 0xff1bc59f);
        box(100, 88, 8, 3, 2, steel);
        box(120, 42, 35, 8, 4, silver);
        for (final x in [127.0, 136.0, 145.0]) {
          box(x, 44, 6, 3, 2, white);
        }
        box(67, 45, 24, 5, 3, silver);
        lens(147, 87, 32);
        c.restore();
      case 'cable':
        final wire = Path()
          ..moveTo(97, 108)
          ..cubicTo(114, 144, 178, 148, 190, 107)
          ..quadraticBezierTo(194, 93, 190, 89);
        stroke(wire, 8, ink);
        c.save();
        c.translate(187, 77);
        c.rotate(-.42);
        line(-5, -10, -5, -23, 3, metal);
        line(5, -10, 5, -23, 3, metal);
        box(-11, -12, 22, 22, 5, navy, ink);
        box(-6, 6, 12, 12, 3, ink);
        box(-11, -10, 22, 4, 1, orange);
        c.restore();
        box(80, 19, 66, 34, 9, navy, ink);
        box(91, 28, 44, 16, 5, 0xfffff0de);
        for (final x in [64.0, 129.0]) {
          box(x, 119, 30, 13, 4, ink);
        }
        disc(109, 83, 51, ink);
        disc(107, 80, 49, navy);
        disc(107, 80, 46, orange);
        disc(107, 80, 42, peach);
        disc(107, 80, 38, orange);
        disc(107, 80, 32, 0xfff56724);
        disc(107, 80, 30, white);
        for (final (x, y) in [
          (95.0, 68.0),
          (119.0, 68.0),
          (95.0, 92.0),
          (119.0, 92.0),
        ]) {
          disc(x, y, 10, navy);
          disc(x, y, 8, ink);
          disc(x - 3, y, 1.6, steel);
          disc(x + 3, y, 1.6, steel);
        }
        disc(107, 80, 3, orange);
      case 'mic':
        c.save();
        c.translate(121, 81);
        c.rotate(.79);
        box(-8, 52, 16, 18, 5, ink);
        box(-13, -17, 26, 81, 9, navy, ink, true);
        box(-10, 5, 3, 50, 2, metal);
        box(-14, -17, 28, 7, 2, ink);
        box(-14, -11, 28, 5, 1, orange);
        box(-5, 3, 12, 20, 4, ink);
        box(-2, 6, 6, 5, 2, 0xff7ceccb);
        disc(0, -37, 29, navy);
        disc(-2, -38, 26, steel);
        c.save();
        c.clipPath(Path()..addOval(const Rect.fromLTWH(-28, -64, 52, 52)));
        for (var i = -75.0; i <= 75; i += 6) {
          line(i - 30, -70, i + 30, -10, 2, metal);
          line(i + 30, -70, i - 30, -10, 2, metal);
        }
        c.restore();
        box(-30, -40, 60, 7, 3, navy);
        box(-29, -40, 56, 2, 1, silver);
        c.restore();
        for (int i = 0; i < 3; i++) {
          final a = -1.65 + i * .46;
          line(
            146 + 40 * math.cos(a),
            54 + 40 * math.sin(a),
            146 + 51 * math.cos(a),
            54 + 51 * math.sin(a),
            4,
            0xff1eac95,
          );
        }
      case 'camera':
        box(52, 48, 129, 65, 13, metal, ink);
        box(46, 51, 138, 73, 14, navy, ink);
        box(62, 41, 19, 11, 4, ink);
        box(63, 40, 17, 4, 2, orange);
        box(95, 32, 53, 34, 10, navy, metal);
        box(106, 38, 30, 9, 3, cloud);
        box(46, 50, 138, 19, 7, steel, metal);
        box(48, 60, 32, 62, 9, navy, ink, true);
        for (double i = 0; i < 4; i++) {
          line(55 + i * 5, 75, 55 + i * 5, 110, 1.4, metal);
        }
        box(160, 56, 14, 6, 2, white);
        lens(123, 87, 43);
      case 'laptop':
        box(53, 30, 134, 93, 9, metal, ink);
        box(55, 32, 130, 89, 8, ink);
        box(60, 38, 120, 74, 4, sky, blue);
        c.save();
        c.clipRect(const Rect.fromLTWH(60, 38, 120, 74));
        disc(165, 112, 55, 0xff2942bc);
        disc(95, 119, 51, 0xff789aff);
        disc(144, 82, 25, 0xffffb75a);
        c.restore();
        disc(120, 35, 1, steel);
        box(39, 116, 162, 13, 6, steel, metal);
        box(38, 116, 164, 7, 4, cloud, silver);
        box(102, 116, 36, 4, 2, steel);
      case 'speaker':
        box(83, 14, 74, 47, 13, ink, navy);
        box(92, 22, 56, 22, 8, 0xfffff0de);
        box(80, 31, 85, 103, 12, navy, ink);
        box(77, 30, 80, 101, 12, metal, navy);
        box(81, 34, 72, 94, 10, navy, ink);
        disc(117, 91, 30, orange);
        disc(117, 91, 27, ink);
        disc(117, 91, 21, navy);
        disc(117, 91, 11, ink);
        disc(117, 50, 10, ink);
        disc(117, 50, 6, metal);
        disc(143, 46, 2, peach);
      case 'tripod':
        for (final x in [68.0, 120.0, 172.0]) {
          line(120, 54, x, 130, 8, navy);
          line(120 + (x - 120) * .6, 100, x, 130, 5, metal);
          line(120 + (x - 120) * .91, 124, x, 130, 8, ink);
        }
        box(115, 34, 10, 39, 4, ink);
        box(102, 25, 36, 21, 5, navy);
        box(95, 21, 49, 8, 3, ink);
        box(106, 57, 28, 9, 4, orange);
        line(120, 36, 163, 51, 4, metal);
        line(154, 48, 178, 57, 7, ink);
      case 'router':
        for (final x in [69.0, 120.0, 171.0]) {
          line(x, 86, x + (x - 120) * .18, 25, 8, navy);
          line(x, 86, x, 73, 11, ink);
        }
        box(52, 77, 136, 47, 13, steel, metal);
        box(52, 72, 136, 42, 12, white, silver);
        box(52, 95, 136, 28, 10, white, cloud);
        for (var i = 0; i < 5; i++) {
          disc(71 + 10.0 * i, 109, 2.5, 0xff179c82);
        }
        box(150, 107, 23, 4, 2, steel);
        for (final r in [11.0, 22.0, 33.0]) {
          c.drawArc(
            Rect.fromCircle(center: const Offset(120, 63), radius: r),
            -2.34,
            1.54,
            false,
            fill(blue)
              ..strokeWidth = 5
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round,
          );
        }
      case 'screen':
        line(120, 70, 120, 131, 6, navy);
        line(120, 108, 87, 132, 5, navy);
        line(120, 108, 153, 132, 5, navy);
        box(54, 29, 132, 74, 4, white, silver);
        box(47, 23, 146, 10, 4, navy);
        box(51, 99, 138, 7, 3, ink);
        for (double i = 0; i < 3; i++) {
          box(
            80 + 17 * i,
            76 - 10 * i,
            11,
            13 + 10.0 * i,
            3,
            i == 2 ? orange : blue,
          );
        }
        for (double i = 0; i < 3; i++) {
          box(134, 54 + 12 * i, 33 - 5.0 * i, 5, 2, steel);
        }
      case 'pointer':
        c.save();
        c.translate(120, 80);
        c.rotate(.59);
        box(-18, -58, 36, 118, 18, navy, ink, true);
        disc(0, -35, 12, ink);
        disc(0, -35, 8, orange);
        disc(0, -12, 8, metal);
        disc(0, 8, 8, metal);
        box(-8, 37, 16, 4, 2, steel);
        c.restore();
      case 'hdmi':
      case 'adapter':
        final adapter = icon == 'adapter';
        final lead = Path()
          ..moveTo(76, 73)
          ..cubicTo(32, 150, 199, 163, 164, 79);
        stroke(lead, 10, ink);
        for (final sign in [-1.0, 1.0]) {
          c.save();
          c.translate(120 + sign * 45, 69);
          c.rotate(-sign * .3);
          if (adapter && sign == 1) {
            box(-23, -39, 46, 58, 9, steel, metal, true);
            box(-16, -31, 32, 9, 2, ink);
            box(-11, -29, 22, 3, 1, peach);
            box(-15, -13, 30, 6, 2, navy);
          } else {
            final w = adapter ? 15.0 : 27.0;
            box(-w / 2, -37, w, 23, 3, silver, metal);
            box(-w / 2 + 2, -35, w - 4, 4, 1, adapter ? cloud : peach);
            box(-w / 2 - 4, -21, w + 8, 37, 6, navy, ink, true);
            box(-w / 2 - 4, -20, w + 8, 5, 1, adapter ? sky : orange);
            box(-8, 13, 16, 11, 3, ink);
          }
          c.restore();
        }
      default:
        box(65, 43, 110, 80, 12, peach, orange);
        box(61, 39, 118, 24, 7, orange);
        box(110, 39, 20, 47, 2, white);
    }
  }
}
