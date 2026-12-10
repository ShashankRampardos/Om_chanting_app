import 'package:flutter/material.dart';
import 'package:om/screens/stats_analytics_screen.dart';
import 'package:om/screens/stats_screen.dart';

class PracticeDrawer extends StatelessWidget {
  const PracticeDrawer({super.key});

  void _openStats(BuildContext context, StatsViewMode mode) {
    //Navigator.pop(context); // Close the left drawer first
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StatsScreen(viewMode: mode)),
    );
  }

  void _openAnalytics(BuildContext context) {
    //Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StatsAnalyticsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF161B22),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text(
                'Practice Analytics',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(
                Icons.self_improvement_rounded,
                color: Color(0xFFFFB01C),
              ),
              title: const Text(
                'Chanting Heatmap',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Om / Bhramari counts & sessions',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () => _openStats(context, StatsViewMode.chanting),
            ),
            ListTile(
              leading: const Icon(Icons.spa_outlined, color: Colors.tealAccent),
              title: const Text(
                'Silent Meditation Heatmap',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Minutes & silent sessions',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () => _openStats(context, StatsViewMode.silent),
            ),
            ListTile(
              leading: const Icon(
                Icons.insights_rounded,
                color: Colors.lightBlueAccent,
              ),
              title: const Text(
                'Merged Overview',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Combined daily practice',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () => _openStats(context, StatsViewMode.merged),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(
                Icons.analytics_outlined,
                color: Colors.purpleAccent,
              ),
              title: const Text(
                'Deep Analytics & History',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Records, time patterns & session log',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () => _openAnalytics(context),
            ),
          ],
        ),
      ),
    );
  }
}
