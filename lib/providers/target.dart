import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Target extends StateNotifier<int> {
  Target() : super(11) {
    _loadSavedTarget();
  }

  static const String _storageKey = 'saved_meditation_target';

  Future<void> _loadSavedTarget() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final int? savedTarget = prefs.getInt(_storageKey);
      if (savedTarget != null && savedTarget > 0) {
        state = savedTarget;
      }
    } catch (e, st) {
      debugPrint('Failed to load saved target: $e\n$st');
    }
  }

  Future<void> setTarget(int target) async {
    state = target;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_storageKey, target);
    } catch (e, st) {
      debugPrint('Failed to save target: $e\n$st');
    }
  }
}

final targetNotifierProvider = StateNotifierProvider<Target, int>((ref) {
  return Target();
});
