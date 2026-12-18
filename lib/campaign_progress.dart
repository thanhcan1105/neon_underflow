import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import 'board.dart';
import 'progress_store.dart';

class CampaignProgress extends ChangeNotifier {
  static const _releasedSectorCountKey = 'unlocked_sector_count';
  static const _defaultReleasedSectorCount = 50;

  final _store = ProgressStore();
  final _records = <int, int>{};
  bool _haptics = true;
  bool _sound = true;
  int _releasedSectorCount = _defaultReleasedSectorCount;
  Future<void> _pendingSave = Future<void>.value();
  bool _disposed = false;

  bool get haptics => _haptics;
  bool get sound => _sound;
  int get releasedSectorCount => _releasedSectorCount;
  int get clearedCount => _records.length;
  bool get isComplete => clearedCount == sectors.length;
  int? bestTurns(int index) => _records[index];
  bool isUnlocked(int index) =>
      index < _releasedSectorCount &&
      (index == 0 || _records.containsKey(index - 1));

  Future<void> load() async {
    final (records, haptics, sound) = await _store.load(sectors.length);
    _records.addAll(records);
    _haptics = haptics;
    _sound = sound;

    final remoteConfig = FirebaseRemoteConfig.instance;
    try {
      await remoteConfig.setDefaults({
        _releasedSectorCountKey: _defaultReleasedSectorCount,
      });
      _releasedSectorCount = _boundedSectorCount(
        remoteConfig.getInt(_releasedSectorCountKey),
      );
      unawaited(_refreshReleasedSectorCount(remoteConfig));
    } catch (_) {
      _releasedSectorCount = _defaultReleasedSectorCount;
    }
  }

  Future<void> _refreshReleasedSectorCount(
    FirebaseRemoteConfig remoteConfig,
  ) async {
    try {
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(minutes: 15),
        ),
      );
      await remoteConfig.fetchAndActivate();
      final count = _boundedSectorCount(
        remoteConfig.getInt(_releasedSectorCountKey),
      );
      if (count == _releasedSectorCount || _disposed) return;
      _releasedSectorCount = count;
      notifyListeners();
    } catch (_) {
      // Keep the cached or default limit when remote config is unavailable.
    }
  }

  int _boundedSectorCount(int count) => count.clamp(1, sectors.length).toInt();

  void recordClear(int index, int turns) {
    final previous = bestTurns(index);
    if (previous != null && previous <= turns) return;
    _records[index] = turns;
    _save(() => _store.saveRecord(index, turns));
    notifyListeners();
  }

  void toggleHaptics() {
    final enabled = _haptics = !_haptics;
    _save(() => _store.saveHaptics(enabled));
    notifyListeners();
  }

  void toggleSound() {
    final enabled = _sound = !_sound;
    _save(() => _store.saveSound(enabled));
    notifyListeners();
  }

  void _save(Future<void> Function() write) {
    _pendingSave = _pendingSave.then((_) => write());
    unawaited(_pendingSave);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
