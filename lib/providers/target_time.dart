import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TargetTime extends StateNotifier<int> {
  TargetTime() : super(11 * 60) {
    _loadSavedTargetTime();
  }

  static const String _storageKey = 'saved_meditation_target_seconds';

  Future<void> _loadSavedTargetTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final int? savedSeconds = prefs.getInt(_storageKey);
      if (savedSeconds != null && savedSeconds > 0) {
        state = savedSeconds;
      }
    } catch (e, st) {
      debugPrint('Failed to load saved target time: $e\n$st');
    }
  }

  Future<void> setTargetTimeInSeconds(int seconds) async {
    if (seconds <= 0) return;
    state = seconds;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_storageKey, seconds);
    } catch (e, st) {
      debugPrint('Failed to save target time: $e\n$st');
    }
  }
}

final targetTimeNotifierProvider = StateNotifierProvider<TargetTime, int>((
  ref,
) {
  return TargetTime();
});
