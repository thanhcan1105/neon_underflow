import 'package:flutter_test/flutter_test.dart';
import 'package:neon_underflow/board.dart';

List<Tile>? route(Board board, Outcome goal) {
  final queue = [(board.first, <Tile>[])];
  final visited = <(Tile, int, int)>{};
  final cells = board.cells.toList();
  for (var cursor = 0; cursor < queue.length; cursor++) {
    final (run, path) = queue[cursor];
    for (final direction in directions) {
      final next = board.move(run, direction);
      if (identical(next, run)) continue;
      final route = [...path, direction];
      if (next.outcome == goal) return route;
      if (next.outcome != Outcome.playing) continue;
      var mask = 0;
      for (var i = 0; i < cells.length; i++) {
        if (next.collected.contains(cells[i])) mask |= 1 << i;
      }
      if (visited.add((next.position, next.turn, mask))) {
        queue.add((next, route));
      }
    }
  }
  return null;
}

void main() {
  test('every sector has an escape route under the flood timer', () {
    expect(sectors, hasLength(100));
    final bestTurns = <int>[];
    for (final sector in sectors) {
      final board = Board(sector);
      final solution = route(board, Outcome.escaped);
      expect(solution, isNotNull, reason: sector.name);
      final run = solution!.fold(board.first, board.move);
      expect(run.outcome, Outcome.escaped, reason: sector.name);
      expect(run.collected, board.cells);
      bestTurns.add(run.turn);
    }
    expect(bestTurns.take(10), [15, 26, 23, 19, 17, 24, 26, 26, 36, 38]);
  });

  test('blocked moves do not spend a turn and flood spreads one ring', () {
    final board = Board(sectors.first);
    expect(board.move(board.first, const Tile(0, -1)), same(board.first));
    final second = board.move(
      board.move(board.first, const Tile(1, 0)),
      const Tile(1, 0),
    );
    final third = board.move(second, const Tile(1, 0));
    expect(second.water, board.first.water);
    expect(third.water, {...second.water, ...board.floodFront(second.water)});
    expect(third.collected.length, 1);
  });

  test('the spillway can flood and a terminal run cannot move', () {
    final board = Board(sectors[3]);
    final losingRoute = route(board, Outcome.flooded);
    expect(losingRoute, isNotNull);
    final flooded = losingRoute!.fold(board.first, board.move);
    expect(flooded.outcome, Outcome.flooded);
    expect(board.move(flooded, directions.first), same(flooded));
  });
}
