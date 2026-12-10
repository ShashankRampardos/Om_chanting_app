import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:om/models/meditation_session.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:om/services/auth_services.dart';

/// Holds aggregated practice counts for a single calendar day.
class DailyPracticeStats {
  final int chantCount;
  final int chantSessions;
  final int silentMinutes;
  final int silentSessions;

  const DailyPracticeStats({
    this.chantCount = 0,
    this.chantSessions = 0,
    this.silentMinutes = 0,
    this.silentSessions = 0,
  });
}

/// ============================================================================
/// SESSION PERSISTENCE & OFFLINE-FIRST SYNC PROVIDER
/// ============================================================================
/// Manages the complete lifecycle of completed meditation and chanting sessions:
///   1. Loads persisted sessions from local storage (`SharedPreferences`) on startup.
///   2. Saves newly completed sessions locally first with `isSynced = false`.
///   3. Uploads unsynced sessions in batches to the Go backend (`POST /sessions/sync`).
///   4. Marks confirmed sessions as `isSynced = true` via `copyWith`.
///   5. Aggregates streak, lifetime totals, and yearly heatmap metrics locally.
/// ============================================================================
class SessionNotifier extends StateNotifier<List<MeditationSession>> {
  SessionNotifier() : super([]) {
    _loadLocalSessions();
  }

  static const String _storageKey = 'meditation_sessions_v1';

  // TODO: Replace with your deployed Go backend base URL and auth token storage key
  static const String _baseUrl = 'https://your-go-backend.onrender.com/api/v1';
  static const String _authTokenKey = 'jwt_token';

  bool _isSyncing = false;

  /// Generates a collision-resistant client ID (microsecond timestamp + random hex)
  /// without requiring an external UUID dependency.
  String _generateClientId() {
    final nowMicros = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    final rand = Random.secure()
        .nextInt(0xFFFFFF)
        .toRadixString(16)
        .padLeft(6, '0');
    return '$nowMicros-$rand';
  }

  /// Loads cached sessions from local storage on startup and triggers a background sync.
  Future<void> _loadLocalSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey) ?? [];

    final loaded =
        rawList
            .map(
              (item) => MeditationSession.fromJson(
                jsonDecode(item) as Map<String, dynamic>,
              ),
            )
            .toList()
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    if (mounted) {
      state = loaded;
    }

    await syncPendingSessions();
  }

  /// Serializes and writes the current session list back to `SharedPreferences`.
  Future<void> _saveToDisk(List<MeditationSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = sessions.map((s) => jsonEncode(s.toJson())).toList();
    await prefs.setStringList(_storageKey, encoded);
  }

  /// Persists a completed session locally first (offline-first),
  /// then immediately attempts to sync pending records with the backend.
  Future<void> recordSession({
    required String mode, // 'chanting' or 'silent'
    required int chantCount,
    required int durationSeconds,
  }) async {
    if (durationSeconds <= 0 && chantCount <= 0) return;

    final newSession = MeditationSession(
      clientId: _generateClientId(),
      mode: mode,
      chantCount: chantCount,
      durationSeconds: durationSeconds > 0 ? durationSeconds : chantCount * 5,
      completedAt: DateTime.now(),
      isSynced: false,
    );

    final updated = [newSession, ...state];
    state = updated;
    await _saveToDisk(updated);

    await syncPendingSessions();
  }

  /// Finds all sessions where `isSynced == false` and uploads them to the Go backend.
  Future<void> syncPendingSessions() async {
    if (_isSyncing) return;

    final pending = state.where((s) => !s.isSynced).toList();
    if (pending.isEmpty) return;

    _isSyncing = true;
    try {
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: _authTokenKey);
      if (token == null || token.isEmpty) return;

      final response = await http
          .post(
            Uri.parse('${AuthService.baseUrl}/sessions/sync'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'sessions': pending.map((s) => s.toJson()).toList(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final syncedIds = Set<String>.from(data['synced_ids'] as List? ?? []);

        if (syncedIds.isNotEmpty && mounted) {
          final updated = state.map((session) {
            if (syncedIds.contains(session.clientId)) {
              return session.copyWith(isSynced: true);
            }
            return session;
          }).toList();

          state = updated;
          await _saveToDisk(updated);
          debugPrint('Synced ${syncedIds.length} sessions to Go backend.');
        }
      }
    } catch (e) {
      debugPrint('Session sync deferred (offline/unreachable): $e');
    } finally {
      _isSyncing = false;
    }
  }

  // ---------------------------------------------------------------------------
  // LIFETIME ANALYTICS & YEARLY HEATMAP AGGREGATION HELPERS
  // ---------------------------------------------------------------------------

  /// Total lifetime silent meditation duration in whole minutes.
  int get totalSilentMinutes =>
      state
          .where((s) => s.mode != 'chanting')
          .fold<int>(0, (sum, s) => sum + s.durationSeconds) ~/
      60;

  /// Total lifetime Om / Bhramari chants across all chanting sessions.
  int get totalOmCount => state.fold<int>(0, (sum, s) => sum + s.chantCount);

  /// Total number of completed chanting sessions across all years.
  int get totalChantSessions => state.where((s) => s.mode == 'chanting').length;

  /// Total number of completed silent meditation sessions across all years.
  int get totalSilentSessions =>
      state.where((s) => s.mode != 'chanting').length;

  /// Number of local sessions awaiting upload to the backend.
  int get unsyncedCount => state.where((s) => !s.isSynced).length;

  /// Computes consecutive days of practice ending today or yesterday.
  int get currentStreak {
    if (state.isEmpty) return 0;

    final activeDays = state.map((s) => _dateKey(s.completedAt)).toSet();

    int streak = 0;
    DateTime cursor = DateTime.now();

    if (!activeDays.contains(_dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    while (activeDays.contains(_dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streak;
  }

  /// Aggregates sessions for a single selected year (2026..2100) into an O(1) lookup map.
  Map<String, DailyPracticeStats> getYearlyMetrics(int year) {
    final Map<String, DailyPracticeStats> map = {};

    for (final s in state) {
      if (s.completedAt.year != year) continue;

      final key = _dateKey(s.completedAt);
      final prev = map[key] ?? const DailyPracticeStats();

      if (s.mode == 'chanting') {
        map[key] = DailyPracticeStats(
          chantCount: prev.chantCount + s.chantCount,
          chantSessions: prev.chantSessions + 1,
          silentMinutes: prev.silentMinutes,
          silentSessions: prev.silentSessions,
        );
      } else {
        final mins = (s.durationSeconds / 60).ceil();
        map[key] = DailyPracticeStats(
          chantCount: prev.chantCount,
          chantSessions: prev.chantSessions,
          silentMinutes: prev.silentMinutes + mins,
          silentSessions: prev.silentSessions + 1,
        );
      }
    }
    return map;
  }

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  /// Deletes a single session by [clientId] (useful for removing accidental/test entries).
  Future<void> deleteSession(String clientId) async {
    final updated = state.where((s) => s.clientId != clientId).toList();
    state = updated;
    await _saveToDisk(updated);
  }

  /// Computes the all-time longest consecutive days streak.
  int get bestStreak {
    if (state.isEmpty) return 0;

    final sortedDays =
        state
            .map(
              (s) => DateTime(
                s.completedAt.year,
                s.completedAt.month,
                s.completedAt.day,
              ),
            )
            .toSet()
            .toList()
          ..sort();

    int longest = 1;
    int current = 1;

    for (int i = 1; i < sortedDays.length; i++) {
      final diff = sortedDays[i].difference(sortedDays[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > longest) longest = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return longest;
  }

  /// Total unique calendar days with at least one recorded session.
  int get totalActiveDays =>
      state.map((s) => _dateKey(s.completedAt)).toSet().length;
}

final sessionProvider =
    StateNotifierProvider<SessionNotifier, List<MeditationSession>>(
      (ref) => SessionNotifier(),
    );
