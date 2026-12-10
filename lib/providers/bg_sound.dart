import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:om/models/sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackgroundSound extends StateNotifier<Sound?> {
  BackgroundSound() : super(null) {
    _loadSavedSound();
  }

  static const String _storageKey = 'saved_background_sound';

  Future<void> _loadSavedSound() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? rawJson = prefs.getString(_storageKey);
      if (rawJson == null || rawJson.isEmpty) return;

      final Sound restored = Sound.fromJson(
        jsonDecode(rawJson) as Map<String, dynamic>,
      );

      // Restore only if the downloaded audio file still exists on disk
      if (restored.localPreviewPath.isNotEmpty &&
          await File(restored.localPreviewPath).exists()) {
        state = restored;
      } else {
        await prefs.remove(_storageKey);
      }
    } catch (e, st) {
      debugPrint('Failed to load saved background sound: $e\n$st');
    }
  }

  Future<void> setSound(Sound? sound) async {
    state = sound;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (sound == null) {
        await prefs.remove(_storageKey);
      } else {
        await prefs.setString(_storageKey, jsonEncode(sound.toJson()));
      }
    } catch (e, st) {
      debugPrint('Failed to save background sound: $e\n$st');
    }
  }

  Sound? getSound() => state;
}

final backgroundSoundNotifierProvider =
    StateNotifierProvider<BackgroundSound, Sound?>((ref) {
      return BackgroundSound();
    });
