import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'board.dart';
import 'game_audio.dart';
import 'station_style.dart';

class BoardEffects extends StatelessWidget {
  const BoardEffects({
    super.key,
    required this.board,
    required this.run,
    required this.cue,
    required this.newWater,
  });

  final Board board;
  final Run run;
  final GameCue cue;
  final Set<Tile> newWater;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: Duration(
          milliseconds: switch (cue) {
            GameCue.step => 200,
            GameCue.cell || GameCue.flood => 420,
            GameCue.clear || GameCue.lost => 600,
          },
        ),
        builder: (context, elapsed, _) => CustomPaint(
          painter: _EffectPainter(board, run.position, cue, newWater, elapsed),
        ),
      ),
    );
  }
}

class _EffectPainter extends CustomPainter {
  const _EffectPainter(
    this.board,
    this.position,
    this.cue,
    this.newWater,
    this.elapsed,
  );

  final Board board;
  final Tile position;
  final GameCue cue;
  final Set<Tile> newWater;
  final double elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    if (elapsed >= 1) return;
    final unit = size.width / board.width;
    final rowHeight = size.height / board.height;
    final fade = 1 - elapsed;
    final paint = Paint();
    if (newWater.isNotEmpty) {
      paint.color = water.withValues(alpha: .38 * fade);
      for (final tile in newWater) {
        canvas.drawRect(
          Rect.fromLTWH(
            tile.x * unit,
            tile.y * rowHeight,
            unit,
            rowHeight,
          ).deflate(1),
          paint,
        );
      }
    }

    final color = switch (cue) {
      GameCue.cell => gold,
      GameCue.flood => water,
      GameCue.lost => violet,
      _ => mint,
    };
    final center = Offset(
      (position.x + .5) * unit,
      (position.y + .5) * rowHeight,
    );
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = cue == GameCue.step ? 1.5 : 2.5
      ..color = color.withValues(alpha: .85 * fade);
    canvas.drawCircle(center, unit * (.42 + elapsed * .85), paint);

    if (cue == GameCue.cell || cue == GameCue.clear) {
      paint.style = PaintingStyle.fill;
      for (var index = 0; index < 8; index++) {
        final angle = index * math.pi / 4;
        final offset = Offset(math.cos(angle), math.sin(angle));
        canvas.drawCircle(
          center + offset * unit * (.5 + elapsed * 1.1),
          unit * .08 * fade,
          paint,
        );
      }
    }
    if (cue == GameCue.clear || cue == GameCue.lost) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * fade;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(3),
          const Radius.circular(9),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_EffectPainter oldDelegate) =>
      elapsed != oldDelegate.elapsed ||
      board != oldDelegate.board ||
      position != oldDelegate.position ||
      cue != oldDelegate.cue ||
      newWater != oldDelegate.newWater;
}
