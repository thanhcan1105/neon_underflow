import 'package:audioplayers/audioplayers.dart';

enum GameCue { step, cell, flood, clear, lost }

class GameAudio {
  final _steps = _AudioVoice();
  final _events = _AudioVoice();

  Future<void> play(GameCue cue) =>
      (cue == GameCue.step ? _steps : _events).play(cue);

  Future<void> stop() async {
    await Future.wait([_steps.stop(), _events.stop()]);
  }

  Future<void> dispose() async {
    await Future.wait([_steps.dispose(), _events.dispose()]);
  }
}

class _AudioVoice {
  AudioPlayer? _player;
  Future<void> _pending = Future<void>.value();
  var _revision = 0;
  var _disposed = false;

  Future<void> play(GameCue cue) => _enqueue(() async {
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource('audio/${cue.name}.wav'));
  });

  Future<void> stop() => _enqueue(() async => _player?.stop());

  Future<void> _enqueue(Future<void> Function() action) {
    final revision = ++_revision;
    return _pending = _pending.then((_) async {
      if (_disposed || revision != _revision) return;
      try {
        await action();
      } on Exception {
        // Sound can be unavailable on the current device.
      }
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    await _pending;
    try {
      await _player?.dispose();
    } on Exception {
      // The device may already have released the player.
    }
  }
}
