import 'package:flutter/material.dart';

import 'campus.dart';

/// Original decorative artwork shared by Welcome and Home. Map coordinates
/// and real building footprints live separately in features/map.
class CampusLandscape extends StatelessWidget {
  const CampusLandscape({super.key, required this.campus});

  final Campus campus;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ClipRect(child: CustomPaint(painter: _Landscape(campus))),
    ),
  );
}

class _Landscape extends CustomPainter {
  const _Landscape(this.campus);
  final Campus campus;

  @override
  void paint(Canvas canvas, Size size) {
    // The same 400 × 164 artboard scales from a phone header to a tablet.
    canvas.scale(size.width / 400, size.height / 164);
    final art = _CampusArt(canvas);
    art.skyline();
    if (campus == Campus.ksajs) {
      art.heritageHall();
    } else {
      art.academicCentre();
    }
    art.garden();
    art.pin();
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => campus != oldDelegate.campus;
}

class _CampusArt {
  _CampusArt(this.canvas);
  final Canvas canvas;
  static const white = 0xFFFFFCED;
  static const teal = 0xFF116B68;
  static const navy = 0xFF164369;

  void rect(int color, double x, double y, double w, double h) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(color));

  void disc(int color, double x, double y, double r) =>
      canvas.drawCircle(Offset(x, y), r, Paint()..color = Color(color));

  void fill(int color, Path shape) =>
      canvas.drawPath(shape, Paint()..color = Color(color));

  void stroke(int color, double width, Path path) => canvas.drawPath(
    path,
    Paint()
      ..color = Color(color)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke,
  );

  void skyline() {
    disc(0x48FFF5C1, 302, 58, 43);
    disc(0xFFFFD67B, 302, 58, 32);
    for (final (x, y, w) in [
      (56.0, 40.0, 1.0),
      (250.0, 52.0, 0.67),
      (330.0, 29.0, 0.72),
      (14.0, 65.0, 0.6),
    ]) {
      disc(0xEFFFFFFF, x, y, 11 * w);
      disc(0xEFFFFFFF, x + 14 * w, y + 3 * w, 8 * w);
      disc(0xEFFFFFFF, x - 10 * w, y + 4 * w, 7 * w);
      rect(0xEFFFFFFF, x - 28 * w, y + 7 * w, 64 * w, 4 * w);
    }
    for (final (x, y) in [(115.0, 31.0), (135.0, 22.0), (147.0, 37.0)]) {
      stroke(
        0xFF487A91,
        1.4,
        Path()
          ..moveTo(x - 5, y - 2)
          ..quadraticBezierTo(x - 2, y - 2, x, y + 1)
          ..quadraticBezierTo(x + 2, y - 3, x + 5, y - 3),
      );
    }
    fill(
      0xFF99D9D5,
      Path()
        ..moveTo(0, 53)
        ..lineTo(24, 60)
        ..lineTo(61, 53)
        ..lineTo(128, 82)
        ..lineTo(155, 71)
        ..lineTo(191, 86)
        ..lineTo(267, 61)
        ..lineTo(309, 72)
        ..lineTo(355, 45)
        ..lineTo(400, 56)
        ..lineTo(400, 136)
        ..lineTo(0, 136),
    );
    fill(
      0xFF5ABBB0,
      Path()
        ..moveTo(0, 69)
        ..quadraticBezierTo(34, 48, 104, 83)
        ..lineTo(146, 91)
        ..lineTo(222, 87)
        ..lineTo(278, 77)
        ..lineTo(316, 81)
        ..lineTo(377, 62)
        ..lineTo(400, 63)
        ..lineTo(400, 134)
        ..lineTo(0, 134),
    );
    for (int i = 0; i < 28; i++) {
      disc(
        i % 3 == 0 ? 0xFF3BA993 : 0xFF269B89,
        i * 15.0,
        98 + (i * 17 % 8),
        13 + (i * 11 % 9).toDouble(),
      );
    }
    rect(0xFF77C977, 0, 113, 400, 51);
    rect(0xFFD8EF90, 0, 121, 400, 5);
  }

  void heritageHall() {
    rect(0xFFFFE8B4, 81, 78, 238, 39);
    fill(
      0xFFD35238,
      Path()
        ..moveTo(73, 81)
        ..lineTo(95, 62)
        ..lineTo(305, 62)
        ..lineTo(327, 81),
    );
    for (int i = 0; i < 5; i++) {
      rect(0x80FFA15A, 94 - i * 3, 63 + i * 3.4, 212 + i * 6, 1.3);
    }
    rect(0xFF85384A, 73, 80, 254, 3);
    rect(0xFFE4AD78, 81, 83, 238, 4);
    for (int i = 0; i < 16; i++) {
      final x = 86 + i * 14.6;
      rect(navy, x, 88, 9, 11);
      rect(teal, x, 102, 9, 13);
      rect(white, x - 4, 83, 4, 33);
      rect(white, x + 4, 88, 1, 11);
      rect(white, x - 2, 97, 12, 2);
    }
    rect(white, 78, 99, 244, 3);
    rect(0xFFF4BF87, 79, 114, 242, 4);
    // Central entrance with shaded arches, columns and a terracotta gable.
    rect(0xFFA95744, 155, 73, 90, 44);
    rect(white, 160, 71, 80, 47);
    for (final x in [171.0, 194.0, 217.0]) {
      disc(navy, x + 6, 103, 6);
      rect(navy, x, 103, 12, 14);
      rect(0xFFF4BF87, x - 4, 96, 2, 21);
      rect(0xFF4695A1, x, 88, 12, 5);
    }
    rect(0xFFE4AD78, 157, 93, 86, 3);
    rect(white, 157, 91, 86, 3);
    fill(
      0xFFE16B3C,
      Path()
        ..moveTo(148, 81)
        ..lineTo(200, 47)
        ..lineTo(252, 81),
    );
    fill(
      white,
      Path()
        ..moveTo(152, 83)
        ..lineTo(200, 52)
        ..lineTo(248, 83),
    );
    fill(
      0xFFFFCE8D,
      Path()
        ..moveTo(167, 80)
        ..lineTo(200, 59)
        ..lineTo(233, 80),
    );
    rect(0xFFCA7C50, 154, 82, 92, 2);
    disc(white, 200, 72, 7);
    disc(navy, 200, 72, 5);
    stroke(
      white,
      1.1,
      Path()
        ..moveTo(200, 69)
        ..lineTo(200, 72)
        ..lineTo(203, 73),
    );
    for (int i = 0; i < 3; i++) {
      rect(0xFFE8BA8D, 157 - i * 4, 116 + i * 2.5, 86 + i * 8, 2.5);
      rect(white, 157 - i * 4, 116 + i * 2.5, 86 + i * 8, 1);
    }
  }

  void academicCentre() {
    // A cooler facade and staggered wings distinguish the newer campus.
    for (final x in [72.0, 224.0]) {
      rect(0xFFEDF6F3, x, 76, 104, 43);
      rect(navy, x - 4, 73, 112, 4);
      for (int row = 0; row < 3; row++) {
        rect(0xFF256686, x, 80 + row * 13, 104, 8);
        rect(0xFF5DA4B3, x, 81 + row * 13, 104, 3);
      }
      for (int i = 0; i < 9; i++) {
        rect(white, x + i * 12, 77, 4, 41);
      }
      rect(0xFFFFAE53, x + 23, 67, 8, 52);
    }
    rect(0xFFEA9961, 149, 62, 102, 57);
    rect(white, 155, 60, 90, 56);
    rect(navy, 169, 65, 62, 52);
    for (int i = 0; i < 5; i++) {
      rect(0xFF5DC1C8, 170 + i * 12, 67, 10, 33);
    }
    for (int i = 0; i < 3; i++) {
      rect(0xFF256686, 169, 70 + i * 10, 62, 2);
    }
    rect(white, 143, 98, 114, 5);
    rect(navy, 143, 96, 114, 3);
    for (int i = 0; i < 4; i++) {
      rect(white, 172 + i * 17, 102, 5, 16);
    }
    fill(
      0xFF266197,
      Path()
        ..moveTo(139, 63)
        ..lineTo(169, 51)
        ..lineTo(231, 51)
        ..lineTo(261, 63),
    );
    rect(navy, 139, 62, 122, 3);
    rect(white, 148, 118, 104, 3);
  }

  void garden() {
    fill(
      0xFFFFEDC8,
      Path()
        ..moveTo(183, 123)
        ..lineTo(217, 123)
        ..lineTo(265, 164)
        ..lineTo(135, 164),
    );
    for (final mirror in [false, true]) {
      canvas.save();
      if (mirror) {
        canvas.translate(400, 0);
        canvas.scale(-1, 1);
      }
      fill(
        0xFF50B274,
        Path()
          ..moveTo(0, 118)
          ..quadraticBezierTo(92, 134, 177, 129)
          ..lineTo(105, 152)
          ..lineTo(0, 164),
      );
      for (final (x, y, s) in [(67.0, 118.0, 0.58), (33.0, 124.0, 1.0)]) {
        canvas.save();
        canvas.translate(x, y);
        canvas.scale(s);
        stroke(
          0xFF665447,
          5,
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-4, -28, 7, -57),
        );
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(7, -57);
          canvas.scale(side, 1);
          for (int i = 0; i < 4; i++) {
            canvas.rotate(0.5);
            fill(
              [0xFF078570, 0xFF076358, 0xFF289A64, 0xFF077864][i],
              Path()
                ..moveTo(-2, 2)
                ..quadraticBezierTo(6, -32, 32, -26)
                ..quadraticBezierTo(18, -22, 14, -12)
                ..lineTo(12, -16)
                ..quadraticBezierTo(8, -3, -2, 2),
            );
          }
          canvas.restore();
        }
        canvas.restore();
      }
      for (int i = 0; i < 14; i++) {
        disc(
          i.isEven ? 0xFF339965 : 0xFF84C754,
          10 + i * 10,
          115 + (i % 4).toDouble(),
          13 - (i % 8).toDouble(),
        );
      }
      fill(
        0xFF187866,
        Path()
          ..moveTo(0, 95)
          ..quadraticBezierTo(50, 109, 46, 124)
          ..quadraticBezierTo(106, 119, 138, 164)
          ..lineTo(0, 164),
      );
      for (int i = 0; i < 10; i++) {
        disc(i % 2 == 0 ? 0xFF0B5D56 : 0xFF087863, i * 9.0, 122 + i * 3, 13);
        disc(
          i % 3 == 0 ? 0xFFFFDC69 : 0xFFFF8956,
          i * 10.0,
          114 + i * 2.7 + i % 4,
          2.3,
        );
      }
      canvas.restore();
    }
  }

  void pin() {
    final mark = Path()
      ..moveTo(200, 44)
      ..cubicTo(196, 39, 183, 27, 183, 17)
      ..cubicTo(183, -5, 217, -5, 217, 17)
      ..cubicTo(217, 27, 204, 39, 200, 44)
      ..close();
    canvas.drawShadow(mark, const Color(0x891A465E), 4, false);
    stroke(0xFFFFFFFF, 4, mark);
    fill(0xFF1559CB, mark);
    disc(0xFFFFFFFF, 200, 17, 8);
    disc(0xFF00AB83, 200, 17, 4);
  }
}
