import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'board.dart';
import 'station_style.dart';

class SectorPainter extends CustomPainter {
  const SectorPainter(this.board, this.run);
  final Board board;
  final Run run;

  @override
  void paint(Canvas canvas, Size size) {
    final tileWidth = size.width / board.width;
    final tileHeight = size.height / board.height;
    canvas.save();
    canvas.scale(tileWidth / 40, tileHeight / 40);
    final threat = (run.turn + 1) % board.sector.pulse == 0
        ? board.floodFront(run.water)
        : const <Tile>{};
    final open = run.collected.length == board.cells.length;
    final paint = Paint();

    for (var y = 0; y < board.height; y++) {
      for (var x = 0; x < board.width; x++) {
        final tile = Tile(x, y);
        canvas.save();
        canvas.translate(x * 40, y * 40);
        final wall = !board.floor(tile);
        final wet = run.water.contains(tile);
        paint.color = wall
            ? const Color(0xff223a3c)
            : wet
            ? const Color(0xff176687)
            : (x + y).isEven
            ? const Color(0xff183234)
            : const Color(0xff142a2e);
        canvas.drawRect(const Rect.fromLTWH(1, 1, 38, 38), paint);
        if (wall) {
          final block = const Rect.fromLTWH(4, 4, 32, 32);
          paint.shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff758f8c), Color(0xff43595b)],
          ).createShader(block);
          canvas.drawRect(block, paint);
          paint.shader = null;
          paint.color = const Color(0xff182c2d);
          canvas.drawRect(const Rect.fromLTWH(7, 29, 3, 3), paint);
          canvas.drawRect(const Rect.fromLTWH(30, 29, 3, 3), paint);
          canvas.restore();
          continue;
        }
        if (wet) {
          paint
            ..color = const Color(0xffa7e9ff)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6;
          for (var row = 0; row < 3; row++) {
            final y = 13.0 + 6 * row;
            final wave = Path()
              ..moveTo(6, y)
              ..cubicTo(11, y - 4, 16, y + 4, 20, y)
              ..cubicTo(25, y - 4, 29, y + 4, 34, y);
            canvas.drawPath(wave, paint);
          }
          paint.style = PaintingStyle.fill;
        }
        if (threat.contains(tile)) {
          paint
            ..color = const Color(0xffa7e9ff)
            ..strokeWidth = 2;
          for (var i = 4.0; i < 34; i += 6) {
            canvas.drawLine(Offset(i, 3), Offset(i + 3, 3), paint);
            canvas.drawLine(Offset(i, 37), Offset(i + 3, 37), paint);
            canvas.drawLine(Offset(3, i), Offset(3, i + 3), paint);
            canvas.drawLine(Offset(37, i), Offset(37, i + 3), paint);
          }
        }
        if (tile == board.exit) {
          const hatch = Rect.fromLTWH(5, 5, 30, 30);
          paint.color = background;
          canvas.drawRect(hatch, paint);
          paint
            ..color = open ? mint : violet
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2;
          canvas.drawRect(hatch, paint);
          paint.style = PaintingStyle.fill;
          final glyph = TextPainter(
            text: TextSpan(
              text: open ? 'GO' : 'EXIT',
              style: TextStyle(
                color: paint.color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          glyph.paint(
            canvas,
            Offset(20 - glyph.width / 2, 20 - glyph.height / 2),
          );
          glyph.dispose();
        }
        if (board.cells.contains(tile) && !run.collected.contains(tile)) {
          canvas.save();
          canvas.translate(20, 20);
          canvas.rotate(math.pi / 4);
          paint.color = background;
          canvas.drawRect(const Rect.fromLTWH(-10, -10, 20, 20), paint);
          paint.color = wet ? const Color(0xffa28f67) : gold;
          canvas.drawRect(const Rect.fromLTWH(-8, -8, 16, 16), paint);
          paint.color = const Color(0xff634723);
          canvas.drawRect(const Rect.fromLTWH(-2, -2, 4, 4), paint);
          canvas.restore();
        }
        if (tile == run.position) {
          paint.color = mint;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(10, 8, 20, 24),
              const Radius.circular(2),
            ),
            paint,
          );
          paint.color = const Color(0xff215448);
          canvas.drawRect(const Rect.fromLTWH(13, 13, 14, 8), paint);
          paint.color = ink;
          canvas.drawRect(const Rect.fromLTWH(22, 15, 3, 3), paint);
        }
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SectorPainter oldDelegate) =>
      oldDelegate.board != board || oldDelegate.run != run;
}
