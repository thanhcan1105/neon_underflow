import 'dart:math' show Point;

part 'expanded_sectors.dart';

typedef Tile = Point<int>;
const directions = [Tile(0, -1), Tile(-1, 0), Tile(0, 1), Tile(1, 0)];

class Sector {
  const Sector(this.name, this.brief, this.pulse, this.map);
  final String name;
  final String brief;
  final int pulse;
  final List<String> map;
}

enum Outcome { playing, escaped, flooded, trapped }

class Board {
  Board(this.sector) {
    final breaches = <Tile>{};
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final tile = Tile(x, y);
        switch (sector.map[y][x]) {
          case 'S':
            start = tile;
          case 'E':
            exit = tile;
          case 'C':
            cells.add(tile);
          case '~':
            breaches.add(tile);
        }
      }
    }
    first = Run(
      start,
      0,
      const {},
      Set.unmodifiable(breaches),
      Outcome.playing,
    );
  }

  final Sector sector;
  late final Tile start, exit;
  final cells = <Tile>{};
  late final Run first;
  int get width => sector.map.first.length;
  int get height => sector.map.length;

  bool floor(Tile tile) =>
      tile.x >= 0 &&
      tile.x < width &&
      tile.y >= 0 &&
      tile.y < height &&
      sector.map[tile.y][tile.x] != '#';

  Set<Tile> floodFront(Set<Tile> water) => {
    for (final wet in water)
      for (final direction in directions)
        if (floor(wet + direction) && !water.contains(wet + direction))
          wet + direction,
  };

  Run move(Run run, Tile direction) {
    final position = run.position + direction;
    if (run.outcome != Outcome.playing ||
        !directions.contains(direction) ||
        !floor(position) ||
        run.water.contains(position)) {
      return run;
    }
    final turn = run.turn + 1;
    final collected = cells.contains(position)
        ? Set<Tile>.unmodifiable({...run.collected, position})
        : run.collected;
    final water = turn % sector.pulse == 0
        ? Set<Tile>.unmodifiable({...run.water, ...floodFront(run.water)})
        : run.water;
    final Outcome outcome;
    if (water.contains(position) || water.contains(exit)) {
      outcome = Outcome.flooded;
    } else if (position == exit && collected.length == cells.length) {
      outcome = Outcome.escaped;
    } else if (directions.every(
      (direction) =>
          !floor(position + direction) || water.contains(position + direction),
    )) {
      outcome = Outcome.trapped;
    } else {
      outcome = Outcome.playing;
    }
    return Run(position, turn, collected, water, outcome);
  }
}

class Run {
  const Run(this.position, this.turn, this.collected, this.water, this.outcome);
  final Tile position;
  final int turn;
  final Set<Tile> collected;
  final Set<Tile> water;
  final Outcome outcome;
}

const sectors = [
  Sector(
    "Intake",
    "Collect every power cell, then reach the exit. Water spreads when you move.",
    3,
    [
      "###########",
      "#S..C.....#",
      "#.#####.#E#",
      "#.....#.#.#",
      "#~###...#.#",
      "#.......C.#",
      "###########",
    ],
  ),
  Sector(
    "Switchback",
    "The nearest cell can wait. Look for a route that keeps you ahead of the water.",
    3,
    [
      "###########",
      "#C...#...E#",
      "#.##...##.#",
      "#....S....#",
      "###.###.#.#",
      "#~..#C..C.#",
      "###########",
    ],
  ),
  Sector(
    "The Divide",
    "Both breaches are on the east side. Use the central crossing to reach the west exit.",
    3,
    [
      "###########",
      "#...#....C#",
      "#.#.#.###.#",
      "#C#...S...#",
      "#.###.#.#~#",
      "#E....#..~#",
      "###########",
    ],
  ),
  Sector(
    "Spillway",
    "Water rises every two turns. Plan your return before entering a dead end.",
    2,
    [
      "###########",
      "#E..#..~.~#",
      "#.#.#.###.#",
      "#.#...C...#",
      "#.###.#.#.#",
      "#C..S...C.#",
      "###########",
    ],
  ),
  Sector(
    "Blackwater",
    "Find a route through the three cells before both flood fronts meet.",
    4,
    [
      "###########",
      "#~..#C..E.#",
      "#.#...###.#",
      "#.#S#.....#",
      "#C#.#.###.#",
      "#...C....~#",
      "###########",
    ],
  ),
  Sector(
    "Last Light",
    "Keep the exit approach dry while you clear all three cells.",
    3,
    [
      "###########",
      "#C...#...E#",
      "#.##.#.#..#",
      "#..S...#C.#",
      "#.#.##.##.#",
      "#~#C......#",
      "###########",
    ],
  ),
  Sector(
    "Pressure Lock",
    "Clear the upper loop before the breach reaches the lower passage.",
    3,
    [
      "###########",
      "#S..#C...E#",
      "#.#.#.##..#",
      "#C#...#...#",
      "#.###.#.#.#",
      "#~....#C..#",
      "###########",
    ],
  ),
  Sector(
    "Condenser",
    "Both breaches feed the center. Use the perimeter to reach the exit.",
    6,
    [
      "###########",
      "#C.......E#",
      "#.##.#.##.#",
      "#..C#S#C..#",
      "#.#.#.#.#.#",
      "#.........#",
      "#~..###..~#",
      "###########",
    ],
  ),
  Sector(
    "Night Current",
    "Sweep the lower deck for cells, then take the long way up to the exit.",
    4,
    [
      "#############",
      "#C.........E#",
      "#.###.###.#.#",
      "#...#...#.#.#",
      "#~#...S...#.#",
      "###.#.#.#...#",
      "#C...C...C..#",
      "#############",
    ],
  ),
  Sector(
    "Emergency Ascent",
    "Recover four cells and climb to the exit before water reaches the upper deck.",
    3,
    [
      "#############",
      "#E....#....C#",
      "#.##..#.###.#",
      "#C.#....#...#",
      "##.#.##...#.#",
      "#..#...S#...#",
      "#.##.#.##.#.#",
      "#C...#C....~#",
      "#############",
    ],
  ),
  ..._expandedSectors,
];
