import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;

/// The two providers use the same north-pointing arrow. Rotation is relative
/// to the map, so the arrow also stays correct in a north-up overview.
class TravelMarker extends StatelessWidget {
  const TravelMarker({
    super.key,
    required this.bearing,
    required this.simulated,
  });

  final double? bearing;
  final bool simulated;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Semantics(
      label: simulated ? 'Simulated position' : 'You are here',
      child: Transform.rotate(
        angle: (bearing ?? 0) * math.pi / 180,
        child: CustomPaint(
          size: const Size.square(44),
          painter: _PositionPainter(bearing != null, simulated),
        ),
      ),
    ),
  );

  static Future<google.BitmapDescriptor> googleIcon(bool simulated) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(3);
    _PositionPainter(true, simulated).paint(canvas, const Size.square(44));
    final picture = recorder.endRecording();
    final image = await picture.toImage(132, 132);
    picture.dispose();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return google.BitmapDescriptor.bytes(
        bytes!.buffer.asUint8List(),
        width: 44,
        height: 44,
      );
    } finally {
      image.dispose();
    }
  }
}

class _PositionPainter extends CustomPainter {
  const _PositionPainter(this.arrow, this.simulated);
  final bool arrow;
  final bool simulated;

  @override
  void paint(Canvas canvas, Size size) {
    final color = simulated ? const Color(0xFF713EC4) : const Color(0xFF0662D2);
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      21,
      Paint()..color = color.withValues(alpha: 0.19),
    );
    canvas.drawCircle(center, arrow ? 17 : 12, Paint()..color = Colors.white);
    canvas.drawCircle(center, arrow ? 14 : 9, Paint()..color = color);
    if (!arrow) return;
    final pointer = Path()
      ..moveTo(22, 11)
      ..lineTo(31, 30)
      ..lineTo(22, 26)
      ..lineTo(13, 30)
      ..close();
    canvas.drawPath(pointer, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PositionPainter oldDelegate) =>
      arrow != oldDelegate.arrow || simulated != oldDelegate.simulated;
}
