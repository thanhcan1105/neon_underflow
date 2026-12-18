import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'station_style.dart';

enum StationZone {
  intake('Intake works', water),
  machinery('Machine deck', gold),
  depths('Lower archives', violet);

  const StationZone(this.label, this.light);

  final String label;
  final Color light;

  static StationZone forSector(int index) =>
      values[(index ~/ 2) % values.length];
}

/// Paints one segment of the station cutaway underneath the campaign route.
class StationScene extends CustomPainter {
  const StationScene(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final zone = StationZone.forSector(index);
    final paint = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 360, size.height / 156);

    final bay = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4, 4, 352, 148),
      const Radius.circular(24),
    );
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color.lerp(background, zone.light, .24)!, background],
    ).createShader(bay.outerRect);
    canvas.drawRRect(bay, paint);
    paint
      ..shader = null
      ..color = zone.light.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(bay, paint);

    // The machinery sits behind the opposite bank of each route bend.
    canvas.save();
    if (index.isOdd) {
      canvas.translate(360, 0);
      canvas.scale(-1, 1);
    }
    switch (zone) {
      case StationZone.intake:
        _intake(canvas, paint);
      case StationZone.machinery:
        _machinery(canvas, paint);
      case StationZone.depths:
        _depths(canvas, paint);
    }
    canvas.restore();
    _waterline(canvas, paint, zone.light);
    canvas.restore();
  }

  void _intake(Canvas canvas, Paint paint) {
    const center = Offset(282, 76);
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xff081e28);
    canvas.drawCircle(center, 60, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0xff355864);
    canvas.drawCircle(center, 55, paint);
    paint
      ..strokeWidth = 3
      ..color = water.withValues(alpha: .42);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final ray = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(center + ray * 12, center + ray * 49, paint);
    }
    canvas.drawCircle(center, 12, paint);
  }

  void _machinery(Canvas canvas, Paint paint) {
    for (var i = 0; i < 3; i++) {
      final x = 226.0 + i * 39;
      final tank = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 23 + (i.isOdd ? 12 : 0), 33, 104),
        const Radius.circular(12),
      );
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xff303d38);
      canvas.drawRRect(tank, paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xff72735c);
      canvas.drawRRect(tank, paint);
      paint
        ..strokeWidth = 2
        ..color = gold.withValues(alpha: .66);
      canvas.drawLine(Offset(x + 8, 69), Offset(x + 25, 69), paint);
      canvas.drawLine(Offset(x + 8, 77), Offset(x + 25, 77), paint);
    }
  }

  void _depths(Canvas canvas, Paint paint) {
    final window = RRect.fromRectAndRadius(
      const Rect.fromLTWH(221, 22, 120, 105),
      const Radius.circular(19),
    );
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xff17182e);
    canvas.drawRRect(window, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = const Color(0xff574774);
    canvas.drawRRect(window, paint);
    canvas.drawLine(const Offset(281, 24), const Offset(281, 125), paint);
    paint
      ..style = PaintingStyle.fill
      ..color = violet.withValues(alpha: .55);
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
        Offset(237 + i * 14, 47 + (i * 19 + index * 11) % 50),
        1.5 + i % 3,
        paint,
      );
    }
  }

  void _waterline(Canvas canvas, Paint paint, Color light) {
    final surface = Path()
      ..moveTo(4, 113)
      ..quadraticBezierTo(84, 88, 173, 108)
      ..quadraticBezierTo(258, 128, 356, 102);
    final pool = Path.from(surface)
      ..lineTo(356, 131)
      ..quadraticBezierTo(356, 152, 332, 152)
      ..lineTo(28, 152)
      ..quadraticBezierTo(4, 152, 4, 130)
      ..close();
    paint
      ..style = PaintingStyle.fill
      ..color = water.withValues(alpha: .13);
    canvas.drawPath(pool, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = light.withValues(alpha: .38);
    canvas.drawPath(surface, paint);
    for (var i = 0; i < 8; i++) {
      final x = 24.0 + i * 43;
      final y = 120.0 + (i * 17 + index * 7) % 22;
      canvas.drawLine(Offset(x, y), Offset(x + 10 + i % 4 * 4, y), paint);
    }
  }

  @override
  bool shouldRepaint(StationScene oldDelegate) => index != oldDelegate.index;
}
