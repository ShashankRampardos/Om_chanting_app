import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:om/providers/bg_sound.dart';
import 'package:om/providers/player.dart';
import 'package:om/screens/meditation_timer.dart';
import 'package:om/screens/om_counting.dart';
import 'package:om/screens/settings.dart';
import 'package:om/widgets/practice_drawer.dart';

class TabsScreen extends ConsumerStatefulWidget {
  const TabsScreen({super.key});

  @override
  ConsumerState<TabsScreen> createState() {
    return _TabsScreenState();
  }
}

class _TabsScreenState extends ConsumerState<TabsScreen> {
  static const Color _barSurface = Color(0xFF161B22);
  static const Color _offWhite = Color(0xFFF5F2EB);
  static const Color _chantGold = Color(0xFFFFB01C);

  bool _isBgPlaying = false;
  Widget _body = const OmApp();
  int currentIndex = 0;

  void _openSettings() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withAlpha(160),
        pageBuilder: (_, __, ___) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sound = ref.watch(backgroundSoundNotifierProvider);
    final playerInfo = ref.watch(soundPlayerProvider.notifier);

    final Color activeAccent = currentIndex == 0
        ? _chantGold
        : Colors.cyanAccent;

    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        drawer: const PracticeDrawer(),
        appBar: AppBar(
          backgroundColor: _barSurface.withAlpha(235),
          foregroundColor: _offWhite,
          elevation: 0,
          centerTitle: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: Colors.white12),
          ),
          title: Text(
            currentIndex == 0 ? 'Chanting' : 'Silent Meditation',
            style: const TextStyle(
              color: _offWhite,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          actions: [
            IconButton(
              onPressed: () {
                if (sound != null && !_isBgPlaying) {
                  playerInfo.setPlayer('background sound');
                  playerInfo.play(sound.localPreviewPath, sound.id);
                  setState(() {
                    _isBgPlaying = true;
                  });
                } else if (sound != null) {
                  playerInfo.stop(sound.id);
                  playerInfo.setPlayer(null);
                  setState(() {
                    _isBgPlaying = false;
                  });
                }
              },
              icon: Icon(
                _isBgPlaying
                    ? Icons.music_note_rounded
                    : Icons.music_off_rounded,
                color: _isBgPlaying ? activeAccent : Colors.white70,
              ),
            ),
            IconButton(
              onPressed: _openSettings,
              icon: const Icon(Icons.settings, color: Colors.white70),
            ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/background_images/background1.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(child: _body),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Colors.white12, width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: currentIndex,
            backgroundColor: _barSurface.withAlpha(240),
            selectedItemColor: activeAccent,
            unselectedItemColor: Colors.white54,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 12),
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            onTap: (index) {
              setState(() {
                currentIndex = index;
                if (index == 0) {
                  if (ref.read(soundPlayerProvider.notifier).isPlaying()) {
                    ref.read(soundPlayerProvider.notifier).stop(null);
                  }
                  _body = const OmApp();
                } else if (index == 1) {
                  if (ref.read(soundPlayerProvider.notifier).isPlaying()) {
                    ref.read(soundPlayerProvider.notifier).stop(null);
                  }
                  _body = const MeditationApp();
                }
              });
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(FontAwesomeIcons.om),
                label: 'Chanting',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.light_mode_rounded),
                label: 'Silent meditation',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
