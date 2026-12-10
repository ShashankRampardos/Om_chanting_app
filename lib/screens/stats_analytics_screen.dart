import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:om/models/meditation_session.dart';
import 'package:om/providers/session_provider.dart';

/// ============================================================================
/// DEEP PRACTICE ANALYTICS & SESSION HISTORY SCREEN
/// ============================================================================
/// Displays streaks, 7-day consistency, personal records, time-of-day
/// distribution, and a swipe-to-delete log of recent practice sessions.
/// ============================================================================
class StatsAnalyticsScreen extends ConsumerWidget {
  const StatsAnalyticsScreen({super.key});

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _weekdayShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _formatDuration(int totalSeconds) {
    if (totalSeconds < 60) return '${totalSeconds}s';
    final int totalMinutes = totalSeconds ~/ 60;
    if (totalMinutes < 60) return '${totalMinutes}m';

    final int hours = totalMinutes ~/ 60;
    final int remMins = totalMinutes % 60;
    if (hours < 24) {
      return remMins > 0 ? '${hours}h ${remMins}m' : '${hours}h';
    }
    final int days = hours ~/ 24;
    final int remHours = hours % 24;
    return remHours > 0 ? '${days}d ${remHours}h' : '${days}d';
  }

  String _formatDateLabel(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${_monthNames[dt.month - 1]} ${dt.year} • $hour12:$minute $period';
  }

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionProvider);
    final notifier = ref.read(sessionProvider.notifier);

    // Compute Personal Records & Averages in a single pass
    final Map<String, int> dailyChantTotals = {};
    MeditationSession? longestSilentSession;
    int totalChantCount = 0;
    int chantSessionCount = 0;
    int totalSilentSeconds = 0;
    int silentSessionCount = 0;

    int morningCount = 0; // 04:00 - 11:59
    int afternoonCount = 0; // 12:00 - 16:59
    int eveningCount = 0; // 17:00 - 20:59
    int nightCount = 0; // 21:00 - 03:59

    for (final s in sessions) {
      final hour = s.completedAt.hour;
      if (hour >= 4 && hour < 12) {
        morningCount++;
      } else if (hour >= 12 && hour < 17) {
        afternoonCount++;
      } else if (hour >= 17 && hour < 21) {
        eveningCount++;
      } else {
        nightCount++;
      }

      if (s.mode == 'chanting') {
        totalChantCount += s.chantCount;
        chantSessionCount++;
        final key = _dateKey(s.completedAt);
        dailyChantTotals[key] = (dailyChantTotals[key] ?? 0) + s.chantCount;
      } else {
        totalSilentSeconds += s.durationSeconds;
        silentSessionCount++;
        if (longestSilentSession == null ||
            s.durationSeconds > longestSilentSession.durationSeconds) {
          longestSilentSession = s;
        }
      }
    }

    String bestChantDayLabel = 'No chants yet';
    int maxDayChants = 0;
    dailyChantTotals.forEach((date, count) {
      if (count > maxDayChants) {
        maxDayChants = count;
        bestChantDayLabel = date;
      }
    });

    final int avgChantsPerSession = chantSessionCount > 0
        ? (totalChantCount / chantSessionCount).round()
        : 0;
    final int avgSilentSeconds = silentSessionCount > 0
        ? (totalSilentSeconds ~/ silentSessionCount)
        : 0;

    final activeDateSet = sessions.map((s) => _dateKey(s.completedAt)).toSet();
    final recentSessions = sessions.take(25).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Deep Analytics & History'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. STREAK & LAST 7 DAYS CONSISTENCY CARD
            _SectionCard(
              title: 'Consistency & Streaks',
              icon: Icons.local_fire_department_rounded,
              accentColor: Colors.orangeAccent,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MiniMetricTile(
                          label: 'Current Streak',
                          value: '${notifier.currentStreak} days',
                          valueColor: Colors.orangeAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniMetricTile(
                          label: 'Best Streak',
                          value: '${notifier.bestStreak} days',
                          valueColor: const Color(0xFFFFB01C),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniMetricTile(
                          label: 'Active Days',
                          value: '${notifier.totalActiveDays}',
                          valueColor: Colors.lightBlueAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Last 7 Days',
                      style: TextStyle(color: Colors.white60, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (idx) {
                      final dayDate = DateTime.now().subtract(
                        Duration(days: 6 - idx),
                      );
                      final isDone = activeDateSet.contains(_dateKey(dayDate));
                      final weekdayLetter = _weekdayShort[dayDate.weekday - 1];

                      return Column(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDone
                                  ? const Color(0xFF238636)
                                  : const Color(0xFF21262D),
                              border: Border.all(
                                color: isDone
                                    ? Colors.greenAccent
                                    : Colors.white12,
                              ),
                            ),
                            child: Icon(
                              isDone
                                  ? Icons.check_rounded
                                  : Icons.remove_rounded,
                              size: 16,
                              color: isDone ? Colors.white : Colors.white38,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            weekdayLetter,
                            style: TextStyle(
                              color: isDone ? Colors.white : Colors.white54,
                              fontSize: 11,
                              fontWeight: isDone
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2. PERSONAL RECORDS & AVERAGES
            _SectionCard(
              title: 'Personal Records & Averages',
              icon: Icons.emoji_events_outlined,
              accentColor: const Color(0xFFFFB01C),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _RecordTile(
                          title: 'Best Single-Day Chants',
                          primaryValue: '$maxDayChants',
                          subtitle: bestChantDayLabel,
                          accent: const Color(0xFFFFB01C),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RecordTile(
                          title: 'Longest Silent Session',
                          primaryValue: longestSilentSession != null
                              ? _formatDuration(
                                  longestSilentSession.durationSeconds,
                                )
                              : '0m',
                          subtitle: longestSilentSession != null
                              ? _dateKey(longestSilentSession.completedAt)
                              : 'No sessions yet',
                          accent: const Color(0xFF39D353),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _RecordTile(
                          title: 'Avg Chants / Session',
                          primaryValue: '$avgChantsPerSession',
                          subtitle: '$chantSessionCount total sessions',
                          accent: Colors.amberAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RecordTile(
                          title: 'Avg Silent Duration',
                          primaryValue: _formatDuration(avgSilentSeconds),
                          subtitle: '$silentSessionCount total sessions',
                          accent: Colors.tealAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. TIME-OF-DAY SADHANA BREAKDOWN
            _SectionCard(
              title: 'Practice Time-of-Day Pattern',
              icon: Icons.wb_twilight_rounded,
              accentColor: const Color(0xFF58A6FF),
              child: Column(
                children: [
                  _TimeSlotBar(
                    label: 'Morning (4 AM – 12 PM)',
                    count: morningCount,
                    total: sessions.length,
                    barColor: const Color(0xFFFFB01C),
                  ),
                  const SizedBox(height: 8),
                  _TimeSlotBar(
                    label: 'Afternoon (12 PM – 5 PM)',
                    count: afternoonCount,
                    total: sessions.length,
                    barColor: Colors.orangeAccent,
                  ),
                  const SizedBox(height: 8),
                  _TimeSlotBar(
                    label: 'Evening (5 PM – 9 PM)',
                    count: eveningCount,
                    total: sessions.length,
                    barColor: const Color(0xFF39D353),
                  ),
                  const SizedBox(height: 8),
                  _TimeSlotBar(
                    label: 'Night (9 PM – 4 AM)',
                    count: nightCount,
                    total: sessions.length,
                    barColor: const Color(0xFF58A6FF),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 4. RECENT SESSION HISTORY LOG (SWIPE LEFT TO DELETE)
            _SectionCard(
              title: 'Recent Sessions (${recentSessions.length})',
              icon: Icons.history_rounded,
              accentColor: Colors.purpleAccent,
              trailingHint: 'Swipe left to delete',
              child: recentSessions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'No sessions recorded yet. Complete a chanting or silent session to see it here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recentSessions.length,
                      separatorBuilder: (_, __) =>
                          const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, index) {
                        final item = recentSessions[index];
                        final isChant = item.mode == 'chanting';

                        return Dismissible(
                          key: ValueKey(item.clientId),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                            ),
                          ),
                          onDismissed: (_) {
                            notifier.deleteSession(item.clientId);
                          },
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: isChant
                                  ? const Color(
                                      0xFFFFB01C,
                                    ).withValues(alpha: 0.15)
                                  : const Color(
                                      0xFF39D353,
                                    ).withValues(alpha: 0.15),
                              child: Icon(
                                isChant
                                    ? Icons.self_improvement_rounded
                                    : Icons.spa_outlined,
                                size: 18,
                                color: isChant
                                    ? const Color(0xFFFFB01C)
                                    : const Color(0xFF39D353),
                              ),
                            ),
                            title: Text(
                              isChant
                                  ? '${item.chantCount} Chants • ${_formatDuration(item.durationSeconds)}'
                                  : 'Silent Meditation • ${_formatDuration(item.durationSeconds)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              _formatDateLabel(item.completedAt),
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 11.5,
                              ),
                            ),
                            trailing: Icon(
                              item.isSynced
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_upload_outlined,
                              size: 16,
                              color: item.isSynced
                                  ? Colors.greenAccent
                                  : Colors.amber,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final String? trailingHint;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.child,
    this.trailingHint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (trailingHint != null)
                Text(
                  trailingHint!,
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MiniMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniMetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  final String title;
  final String primaryValue;
  final String subtitle;
  final Color accent;

  const _RecordTile({
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
          const SizedBox(height: 5),
          Text(
            primaryValue,
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white38, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _TimeSlotBar extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color barColor;

  const _TimeSlotBar({
    required this.label,
    required this.count,
    required this.total,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final double ratio = total > 0 ? (count / total) : 0.0;
    final int percent = (ratio * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            Text(
              '$count ($percent%)',
              style: const TextStyle(color: Colors.white54, fontSize: 11.5),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: const Color(0xFF0D1117),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
