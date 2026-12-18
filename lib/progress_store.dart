import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressStore {
  final _preferences = SharedPreferencesAsync();

  Future<(Map<int, int>, bool, bool)> load(int sectorCount) async {
    final records = <int, int>{};
    var haptics = true;
    var sound = true;
    try {
      final saved = await _preferences.getAll(
        allowList: {
          'haptics',
          'sound',
          for (var index = 0; index < sectorCount; index++) 'sector_$index',
        },
      );
      if (saved['haptics'] case final bool enabled) haptics = enabled;
      if (saved['sound'] case final bool enabled) sound = enabled;
      for (var index = 0; index < sectorCount; index++) {
        if (saved['sector_$index'] case final int turns when turns > 0) {
          records[index] = turns;
        }
      }
    } on PlatformException {
      // Allow play without storage.
    }
    return (records, haptics, sound);
  }

  Future<void> saveRecord(int sector, int turns) async {
    try {
      await _preferences.setInt('sector_$sector', turns);
    } on PlatformException {
      // The current session retains the record in memory.
    }
  }

  Future<void> saveHaptics(bool enabled) async {
    try {
      await _preferences.setBool('haptics', enabled);
    } on PlatformException {
      // The current session retains the setting in memory.
    }
  }

  Future<void> saveSound(bool enabled) async {
    try {
      await _preferences.setBool('sound', enabled);
    } on PlatformException {
      // The current session retains the setting in memory.
    }
  }
}
