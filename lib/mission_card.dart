import 'package:flutter/material.dart';

import 'board.dart';
import 'station_style.dart';

class MissionCard extends StatelessWidget {
  const MissionCard({
    super.key,
    required this.board,
    required this.run,
    required this.selected,
    required this.bestTurns,
  });

  final Board board;
  final Run run;
  final int selected;
  final int? bestTurns;

  @override
  Widget build(BuildContext context) {
    final pulse = board.sector.pulse;
    final untilFlood = pulse - run.turn % pulse;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: stationFrame(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _label('SECTOR ${selected + 1} / ${sectors.length}'),
              if (bestTurns case final record?)
                _label('BEST  $record TURNS', mint),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            board.sector.name,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          Text(
            board.sector.brief,
            style: const TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _metric('TURN', '${run.turn}', ink)),
              Expanded(
                child: _metric(
                  'CELLS',
                  '${run.collected.length}/${board.cells.length}',
                  gold,
                ),
              ),
              Expanded(child: _metric('NEXT FLOOD', '$untilFlood', water)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (pulse - untilFlood + 1) / pulse,
              minHeight: 3,
              color: water,
              backgroundColor: line,
              semanticsLabel: 'Flood advances in $untilFlood moves',
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, Color accent) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: TextStyle(
          color: accent,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(width: 5),
      Flexible(child: _label(label)),
    ],
  );

  Widget _label(String text, [Color color = muted]) => Text(
    text,
    style: TextStyle(
      color: color,
      fontSize: 10,
      letterSpacing: .55,
      fontWeight: FontWeight.w700,
    ),
  );
}
