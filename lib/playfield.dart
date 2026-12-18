import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'board.dart';
import 'sector_painter.dart';
import 'station_style.dart';

class Playfield extends StatefulWidget {
  const Playfield({
    super.key,
    required this.board,
    required this.run,
    required this.onMove,
    this.result,
    this.effect,
  });

  final Board board;
  final Run run;
  final ValueChanged<Tile> onMove;
  final Widget? result;
  final Widget? effect;

  @override
  State<Playfield> createState() => _PlayfieldState();
}

class _PlayfieldState extends State<Playfield> {
  int? _pointer;
  Offset _swipeStart = Offset.zero;

  void _tap(Offset point, Size size) {
    final destination = Tile(
      (point.dx / size.width * widget.board.width).floor(),
      (point.dy / size.height * widget.board.height).floor(),
    );
    widget.onMove(destination - widget.run.position);
  }

  void _finishGesture(PointerUpEvent event, Size size) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    final drag = event.localPosition - _swipeStart;
    if (drag.distance < 16) {
      _tap(event.localPosition, size);
      return;
    }
    final horizontal = drag.dx.abs() > drag.dy.abs();
    widget.onMove(
      horizontal
          ? Tile(drag.dx.sign.toInt(), 0)
          : Tile(0, drag.dy.sign.toInt()),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: stationFrame(const Color(0xff091c1f)),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: AspectRatio(
        aspectRatio: widget.board.width / widget.board.height,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: 'Sector map. Swipe or tap an adjacent tile to move.',
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: {
                    // Swiping the board moves the diver even inside the page scroll view.
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(EagerGestureRecognizer.new, (_) {}),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) {
                      if (_pointer != null) return;
                      _pointer = event.pointer;
                      _swipeStart = event.localPosition;
                    },
                    onPointerCancel: (event) {
                      if (_pointer == event.pointer) _pointer = null;
                    },
                    onPointerUp: (event) =>
                        _finishGesture(event, constraints.biggest),
                    child: CustomPaint(
                      painter: SectorPainter(widget.board, widget.run),
                    ),
                  ),
                ),
              ),
              ?widget.result,
              ?widget.effect,
            ],
          ),
        ),
      ),
    ),
  );
}
