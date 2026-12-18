import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board.dart';
import 'board_effects.dart';
import 'campaign_progress.dart';
import 'game_audio.dart';
import 'mission_card.dart';
import 'playfield.dart';

import 'station_style.dart';

class Station extends StatefulWidget {
  const Station({
    super.key,
    required this.initialSector,
    required this.progress,
  });

  final int initialSector;
  final CampaignProgress progress;

  @override
  State<Station> createState() => _StationState();
}

class _StationState extends State<Station> {
  static const _hapticsChannel = MethodChannel('neon_underflow/haptics');
  final _history = <Run>[];
  final _audio = GameAudio();
  final _focus = FocusNode();
  GameCue? _cue;
  Set<Tile> _newWater = const {};
  late int _selected = widget.initialSector;
  late Board _board = Board(sectors[_selected]);
  late Run _run = _board.first;
  var _notice = 'Recover every cell, then reach the exit.';

  void _reset(int index) {
    _selected = index;
    _board = Board(sectors[_selected]);
    _run = _board.first;
    _history.clear();
    _cue = null;
    unawaited(_audio.stop());
    _notice = 'Recover every cell, then reach the exit.';
  }

  void _open(int index) {
    if (!widget.progress.isUnlocked(index)) return;
    setState(() => _reset(index));
  }

  void _move(Tile direction) {
    final next = _board.move(_run, direction);
    if (identical(_run, next)) return;
    final collected = next.collected.length > _run.collected.length;
    final newWater = next.water.difference(_run.water);
    final cue = switch (next.outcome) {
      Outcome.escaped => GameCue.clear,
      Outcome.flooded || Outcome.trapped => GameCue.lost,
      Outcome.playing when collected => GameCue.cell,
      Outcome.playing when newWater.isNotEmpty => GameCue.flood,
      Outcome.playing => GameCue.step,
    };
    setState(() {
      _history.add(_run);
      _run = next;
      _cue = cue;
      _newWater = newWater;
      _notice = switch (_run.outcome) {
        Outcome.escaped => 'Sector cleared.',
        Outcome.flooded =>
          _run.water.contains(_run.position)
              ? 'Water reached your tile.'
              : 'Water reached the exit.',
        Outcome.trapped => 'Water cut off your route.',
        Outcome.playing when collected => 'Power cell recovered.',
        Outcome.playing when _run.turn % _board.sector.pulse == 0 =>
          'The flood advanced one tile.',
        Outcome.playing when _run.position == _board.exit =>
          'The exit needs every power cell.',
        Outcome.playing => 'Route clear.',
      };
    });
    if (widget.progress.sound) unawaited(_audio.play(cue));
    if (_run.outcome == Outcome.escaped) {
      widget.progress.recordClear(_selected, _run.turn);
    }
    if (widget.progress.haptics &&
        (collected || _run.outcome != Outcome.playing)) {
      unawaited(_pulse());
    }
  }

  Future<void> _pulse() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _hapticsChannel.invokeMethod<bool>('pulse');
        return;
      } on MissingPluginException {
        // Fall back when running without the Android host implementation.
      } on PlatformException {
        // Fall back if the device cannot play the native pulse.
      }
    }
    await HapticFeedback.mediumImpact();
  }

  void _undo() {
    if (_history.isEmpty || _run.outcome == Outcome.escaped) return;
    setState(() {
      _run = _history.removeLast();
      _cue = null;
      _notice = 'Previous turn restored.';
    });
    unawaited(_audio.stop());
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final direction = switch (key) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => directions[0],
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => directions[1],
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS => directions[2],
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD => directions[3],
      _ => null,
    };
    if (direction != null) {
      _move(direction);
    } else if (key == LogicalKeyboardKey.keyZ) {
      _undo();
    } else if (key == LogicalKeyboardKey.keyR) {
      _open(_selected);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    unawaited(_audio.dispose());
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cue = _cue;
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 730;
    final spacing = compact ? 10.0 : 16.0;
    return Scaffold(
      body: DecoratedBox(
        decoration: stationBackdrop,
        child: SafeArea(
          child: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _key,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, spacing, 16, 20),
                  children: [
                    _header(),
                    SizedBox(height: spacing),
                    MissionCard(
                      board: _board,
                      run: _run,
                      selected: _selected,
                      bestTurns: widget.progress.bestTurns(_selected),
                    ),
                    SizedBox(height: spacing),
                    Playfield(
                      board: _board,
                      run: _run,
                      onMove: _move,
                      effect: cue == null
                          ? null
                          : BoardEffects(
                              key: ObjectKey(_run),
                              board: _board,
                              run: _run,
                              cue: cue,
                              newWater: _newWater,
                            ),
                      result: _run.outcome == Outcome.playing
                          ? null
                          : _result(),
                    ),
                    SizedBox(height: spacing),
                    _controls(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
    children: [
      const BackButton(),
      Expanded(
        child: Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'NEON '),
              TextSpan(
                text: 'UNDERFLOW',
                style: TextStyle(color: mint),
              ),
            ],
          ),
          maxLines: 1,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.3,
          ),
        ),
      ),
      IconButton(
        tooltip: widget.progress.sound ? 'Mute sound' : 'Unmute sound',
        onPressed: () {
          setState(widget.progress.toggleSound);
          if (!widget.progress.sound) unawaited(_audio.stop());
        },
        icon: Icon(
          widget.progress.sound ? Icons.volume_up : Icons.volume_off,
          color: widget.progress.sound ? mint : muted,
        ),
      ),
      IconButton(
        tooltip: widget.progress.haptics
            ? 'Turn vibration off'
            : 'Turn vibration on',
        onPressed: () {
          setState(widget.progress.toggleHaptics);
          if (widget.progress.haptics) unawaited(_pulse());
        },
        icon: Icon(
          widget.progress.haptics ? Icons.vibration : Icons.smartphone,
          color: widget.progress.haptics ? mint : muted,
        ),
      ),
    ],
  );

  Widget _result() {
    final won = _run.outcome == Outcome.escaped;
    final last = _selected == sectors.length - 1;
    final backToMap =
        last || _selected + 1 >= widget.progress.releasedSectorCount;
    final title = won
        ? (last ? 'Campaign complete' : 'Sector cleared')
        : 'Sector flooded';
    final detail = won ? 'Evacuated in ${_run.turn} turns.' : _notice;
    return ColoredBox(
      color: const Color(0xdb091817),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: stationFrame(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(detail, style: const TextStyle(color: muted)),
              const SizedBox(height: 5),
              FilledButton(
                onPressed: !won
                    ? _undo
                    : backToMap
                    ? () => Navigator.of(context).pop()
                    : () => _open(_selected + 1),
                child: Text(
                  won
                      ? (backToMap ? 'Back to map' : 'Next sector')
                      : 'Undo last turn',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 5,
        children: [
          _legend('You', mint),
          _legend('Cell', gold),
          _legend('Flood', water),
          _legend('Exit', violet),
        ],
      ),
      const SizedBox(height: 7),
      Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                _notice,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Undo move',
            onPressed: _history.isEmpty || _run.outcome == Outcome.escaped
                ? null
                : _undo,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Retry sector',
            onPressed: () => _open(_selected),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: _moveButton(0, Icons.arrow_upward, 'Move up')),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              _moveButton(1, Icons.arrow_back, 'Move left'),
              _moveButton(2, Icons.arrow_downward, 'Move down'),
              _moveButton(3, Icons.arrow_forward, 'Move right'),
            ],
          ),
        ],
      ),
    ],
  );

  Widget _moveButton(int index, IconData icon, String label) =>
      IconButton.filledTonal(
        onPressed: _run.outcome == Outcome.playing
            ? () => _move(directions[index])
            : null,
        tooltip: label,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          side: const BorderSide(color: line),
        ),
      );

  Widget _legend(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: muted, fontSize: 12)),
    ],
  );
}
