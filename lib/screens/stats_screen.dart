import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:om/providers/session_provider.dart';

/// Defines which practice dataset the reusable [StatsScreen] renders.
enum StatsViewMode { chanting, silent, merged }

/// ============================================================================
/// REUSABLE YEARLY PRACTICE HEATMAP SCREEN (2026 - 2100)
/// ============================================================================
/// Renders a single selected year at a time using 12 monthly calendar blocks.
/// Reused across three separate drawer routes: Chanting, Silent, and Merged.
/// ============================================================================
class StatsScreen extends ConsumerStatefulWidget {
  final StatsViewMode viewMode;

  const StatsScreen({super.key, required this.viewMode});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  static const int _startYear = 2026;
  static const int _endYear = 2100;

  late int _selectedYear;
  String? _selectedDateKey;
  int? _selectedMonth;

  static const List<String> _months = [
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

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year.clamp(_startYear, _endYear);
  }

  void _clearSelection() {
    if (_selectedDateKey != null || _selectedMonth != null) {
      setState(() {
        _selectedDateKey = null;
        _selectedMonth = null;
      });
    }
  }

  String get _pageTitle {
    switch (widget.viewMode) {
      case StatsViewMode.chanting:
        return 'Chanting Insights';
      case StatsViewMode.silent:
        return 'Silent Meditation Insights';
      case StatsViewMode.merged:
        return 'Combined Practice Insights';
    }
  }

  Color get _modeAccentColor {
    switch (widget.viewMode) {
      case StatsViewMode.chanting:
        return const Color(0xFFFFB01C);
      case StatsViewMode.silent:
        return const Color(0xFF39D353);
      case StatsViewMode.merged:
        return const Color(0xFF58A6FF);
    }
  }

  /// Formats minutes progressively into minutes -> hours -> days (e.g., 45m, 2h 15m, 1d 4h).
  String _formatDuration(int totalMinutes) {
    if (totalMinutes < 60) {
      return '${totalMinutes}m';
    }
    final int totalHours = totalMinutes ~/ 60;
    final int remMinutes = totalMinutes % 60;

    if (totalHours < 24) {
      return remMinutes > 0
          ? '${totalHours}h ${remMinutes}m'
          : '${totalHours}h';
    }
    final int days = totalHours ~/ 24;
    final int remHours = totalHours % 24;
    return remHours > 0 ? '${days}d ${remHours}h' : '${days}d';
  }

  /// Extracts the primary numeric metric for a day cell based on [viewMode].
  int _getCellValue(DailyPracticeStats? stats) {
    if (stats == null) return 0;
    switch (widget.viewMode) {
      case StatsViewMode.chanting:
        return stats.chantCount;
      case StatsViewMode.silent:
        return stats.silentMinutes;
      case StatsViewMode.merged:
        return stats.chantCount + stats.silentMinutes;
    }
  }

  /// Maps cell intensity to a distinct color palette per view mode.
  Color _getCellColor(int value) {
    if (value <= 0) return const Color(0xFF21262D);

    switch (widget.viewMode) {
      case StatsViewMode.chanting:
        if (value < 11) return const Color(0xFF5C3D0A);
        if (value < 27) return const Color(0xFF9E6A03);
        if (value < 54) return const Color(0xFFD29922);
        return const Color(0xFFFFB01C);

      case StatsViewMode.silent:
        if (value < 10) return const Color(0xFF0E4429);
        if (value < 20) return const Color(0xFF006D32);
        if (value < 40) return const Color(0xFF26A641);
        return const Color(0xFF39D353);

      case StatsViewMode.merged:
        if (value < 15) return const Color(0xFF1B365D);
        if (value < 35) return const Color(0xFF1F6FEB);
        if (value < 70) return const Color(0xFF388BFD);
        return const Color(0xFF79C0FF);
    }
  }

  /// Aggregates stats for a single month (1..12) from [yearlyMap].
  DailyPracticeStats _getMonthStats(
    int month,
    Map<String, DailyPracticeStats> yearlyMap,
  ) {
    final prefix =
        '${_selectedYear.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-';

    int chants = 0;
    int chantSessions = 0;
    int silentMins = 0;
    int silentSessions = 0;

    yearlyMap.forEach((key, stats) {
      if (key.startsWith(prefix)) {
        chants += stats.chantCount;
        chantSessions += stats.chantSessions;
        silentMins += stats.silentMinutes;
        silentSessions += stats.silentSessions;
      }
    });

    return DailyPracticeStats(
      chantCount: chants,
      chantSessions: chantSessions,
      silentMinutes: silentMins,
      silentSessions: silentSessions,
    );
  }

  /// Formats the tap inspection banner for either a selected day or a selected month.
  String _buildSelectionBanner(String label, DailyPracticeStats stats) {
    switch (widget.viewMode) {
      case StatsViewMode.chanting:
        return '$label  →  [${stats.chantCount} chants, ${stats.chantSessions} sessions]';
      case StatsViewMode.silent:
        return '$label  →  [${_formatDuration(stats.silentMinutes)}, ${stats.silentSessions} sessions]';
      case StatsViewMode.merged:
        return '$label  →  [${stats.chantCount} chants, ${stats.chantSessions} sessions]  •  [${_formatDuration(stats.silentMinutes)}, ${stats.silentSessions} sessions]';
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(sessionProvider);
    final notifier = ref.read(sessionProvider.notifier);
    final yearlyMap = notifier.getYearlyMetrics(_selectedYear);

    int yearChants = 0;
    int yearChantSessions = 0;
    int yearSilentMins = 0;
    int yearSilentSessions = 0;

    for (final s in yearlyMap.values) {
      yearChants += s.chantCount;
      yearChantSessions += s.chantSessions;
      yearSilentMins += s.silentMinutes;
      yearSilentSessions += s.silentSessions;
    }

    final String yearlyHeaderSummary = switch (widget.viewMode) {
      StatsViewMode.chanting =>
        '$yearChants Om / Bhramari chants in $_selectedYear ($yearChantSessions sessions)',
      StatsViewMode.silent =>
        '${_formatDuration(yearSilentMins)} silent meditation in $_selectedYear ($yearSilentSessions sessions)',
      StatsViewMode.merged =>
        '$yearChants chants & ${_formatDuration(yearSilentMins)} silent in $_selectedYear (${yearChantSessions + yearSilentSessions} sessions)',
    };

    String? bannerText;
    if (_selectedDateKey != null) {
      final dayStats =
          yearlyMap[_selectedDateKey!] ?? const DailyPracticeStats();
      bannerText = _buildSelectionBanner(_selectedDateKey!, dayStats);
    } else if (_selectedMonth != null) {
      final monthStats = _getMonthStats(_selectedMonth!, yearlyMap);
      final monthLabel = '${_months[_selectedMonth! - 1]} $_selectedYear';
      bannerText = _buildSelectionBanner(monthLabel, monthStats);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _pageTitle,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: const TextStyle(
            fontSize: 21,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (notifier.unsyncedCount > 0)
            TextButton.icon(
              onPressed: () => notifier.syncPendingSessions(),
              icon: const Icon(
                Icons.cloud_upload_outlined,
                size: 18,
                color: Colors.amber,
              ),
              label: Text(
                '${notifier.unsyncedCount} pending',
                style: const TextStyle(color: Colors.amber, fontSize: 12),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(
                Icons.cloud_done_outlined,
                size: 20,
                color: Colors.greenAccent,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Virtualized Horizontal Year Selector (2026 - 2100)
          Container(
            height: 48,
            color: const Color(0xFF161B22),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _endYear - _startYear + 1,
              itemBuilder: (context, index) {
                final year = _startYear + index;
                final isSelected = year == _selectedYear;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$year'),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _selectedYear = year;
                        _selectedDateKey = null;
                        _selectedMonth = null;
                      });
                    },
                    selectedColor: const Color(0xFF1F6FEB),
                    backgroundColor: const Color(0xFF21262D),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Lifetime Summary Cards Row
                  _buildTopLifetimeSummaryRow(notifier),
                  const SizedBox(height: 16),

                  // Single Yearly Monthly-Block Heatmap Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Styled Box Heading for Selected Year Count/Duration
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _modeAccentColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _modeAccentColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 15,
                                color: _modeAccentColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  yearlyHeaderSummary,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Tap directly on this inspection banner to dismiss it
                        if (bannerText != null)
                          GestureDetector(
                            onTap: _clearSelection,
                            child: Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF21262D),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _selectedMonth != null
                                      ? _modeAccentColor.withValues(alpha: 0.6)
                                      : Colors.white24,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      bannerText,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: Colors.white54,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // 12 Month Blocks (4 rows x 3 columns)
                        Column(
                          children: List.generate(4, (rowIdx) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: rowIdx < 3 ? 10 : 0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: List.generate(3, (colIdx) {
                                  final month = rowIdx * 3 + colIdx + 1;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: colIdx < 2 ? 8 : 0,
                                      ),
                                      child: _buildMonthBlock(month, yearlyMap),
                                    ),
                                  );
                                }),
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              'Less ',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                            ...[0, 5, 18, 42, 108].map(
                              (v) => Container(
                                width: 11,
                                height: 11,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _getCellColor(v),
                                  borderRadius: BorderRadius.circular(2.5),
                                ),
                              ),
                            ),
                            const Text(
                              ' More',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Displays lifetime totals across all years in the top summary cards.
  Widget _buildTopLifetimeSummaryRow(SessionNotifier notifier) {
    final bool isMerged = widget.viewMode == StatsViewMode.merged;
    final int totalLifetimeSessions = ref.read(sessionProvider).length;

    final cards = switch (widget.viewMode) {
      StatsViewMode.chanting => [
        _SummaryMetricCard(
          title: 'Streak',
          displayValue: '${notifier.currentStreak}d',
          icon: Icons.local_fire_department_rounded,
          accentColor: Colors.orangeAccent,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Chants',
          displayValue: '${notifier.totalOmCount}',
          icon: Icons.self_improvement_rounded,
          accentColor: const Color(0xFFFFB01C),
        ),
        _SummaryMetricCard(
          title: 'Lifetime Sessions',
          displayValue: '${notifier.totalChantSessions}',
          icon: Icons.repeat_rounded,
          accentColor: Colors.amberAccent,
        ),
      ],
      StatsViewMode.silent => [
        _SummaryMetricCard(
          title: 'Streak',
          displayValue: '${notifier.currentStreak}d',
          icon: Icons.local_fire_department_rounded,
          accentColor: _modeAccentColor,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Silent',
          displayValue: _formatDuration(notifier.totalSilentMinutes),
          icon: Icons.timer_outlined,
          accentColor: Colors.tealAccent,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Sessions',
          displayValue: '${notifier.totalSilentSessions}',
          icon: Icons.spa_outlined,
          accentColor: Colors.greenAccent,
        ),
      ],
      StatsViewMode.merged => [
        _SummaryMetricCard(
          title: 'Streak',
          displayValue: '${notifier.currentStreak}d',
          icon: Icons.local_fire_department_rounded,
          accentColor: _modeAccentColor,
          isCompactLayout: true,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Om',
          displayValue: '${notifier.totalOmCount}',
          icon: Icons.self_improvement_rounded,
          accentColor: const Color(0xFFFFB01C),
          isCompactLayout: true,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Silent',
          displayValue: _formatDuration(notifier.totalSilentMinutes),
          icon: Icons.timer_outlined,
          accentColor: Colors.tealAccent,
          isCompactLayout: true,
        ),
        _SummaryMetricCard(
          title: 'Lifetime Sessions',
          displayValue: '$totalLifetimeSessions',
          icon: Icons.check_circle_outline_rounded,
          accentColor: _modeAccentColor,
          isCompactLayout: true,
        ),
      ],
    };

    final double gap = isMerged ? 6.0 : 10.0;

    return Row(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          Expanded(child: cards[i]),
          if (i < cards.length - 1) SizedBox(width: gap),
        ],
      ],
    );
  }

  Widget _buildMonthBlock(
    int month,
    Map<String, DailyPracticeStats> yearlyMap,
  ) {
    final daysInMonth = DateUtils.getDaysInMonth(_selectedYear, month);
    final firstWeekdayOffset = DateTime(_selectedYear, month, 1).weekday - 1;
    final totalSlots = firstWeekdayOffset + daysInMonth;
    final rowCount = (totalSlots / 7).ceil();
    final isMonthSelected = _selectedMonth == month;

    // Outer GestureDetector catches taps on month title/padding/empty slots,
    // while inner day-cell GestureDetectors win the gesture arena on cell taps.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedDateKey = null;
          _selectedMonth = isMonthSelected ? null : month;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: isMonthSelected ? _modeAccentColor : Colors.white10,
            width: isMonthSelected ? 1.2 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _months[month - 1],
              style: TextStyle(
                color: isMonthSelected ? _modeAccentColor : Colors.white70,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Column(
              children: List.generate(rowCount, (r) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: List.generate(7, (c) {
                      final slot = r * 7 + c;
                      final day = slot - firstWeekdayOffset + 1;

                      if (day < 1 || day > daysInMonth) {
                        return const Expanded(child: SizedBox(height: 14));
                      }

                      final dateKey =
                          '${_selectedYear.toString().padLeft(4, '0')}-'
                          '${month.toString().padLeft(2, '0')}-'
                          '${day.toString().padLeft(2, '0')}';

                      final value = _getCellValue(yearlyMap[dateKey]);
                      final isSelected = _selectedDateKey == dateKey;

                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedMonth = null;
                              _selectedDateKey = _selectedDateKey == dateKey
                                  ? null
                                  : dateKey;
                            });
                          },
                          child: Container(
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 0.8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _getCellColor(value),
                              borderRadius: BorderRadius.circular(2.5),
                              border: isSelected
                                  ? Border.all(color: Colors.white, width: 1.2)
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final String title;
  final String displayValue;
  final IconData icon;
  final Color accentColor;
  final bool isCompactLayout;

  const _SummaryMetricCard({
    required this.title,
    required this.displayValue,
    required this.icon,
    required this.accentColor,
    this.isCompactLayout = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isCompactLayout ? 10 : 12,
        horizontal: isCompactLayout ? 7 : 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: isCompactLayout ? 17 : 20),
          SizedBox(height: isCompactLayout ? 5 : 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              displayValue,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontSize: isCompactLayout ? 14.5 : 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white60,
              fontSize: isCompactLayout ? 10 : 11,
            ),
          ),
        ],
      ),
    );
  }
}
