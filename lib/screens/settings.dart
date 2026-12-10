import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:om/main.dart';
import 'package:om/models/sound.dart';
import 'package:om/providers/alert_sound.dart';
import 'package:om/providers/bg_sound.dart';
import 'package:om/providers/player.dart';
import 'package:om/providers/target.dart';
import 'package:om/providers/target_time.dart';
import 'package:om/screens/about.dart';
import 'package:om/screens/auth/login.dart';
import 'package:om/screens/sound_picker.dart';
import 'package:om/services/auth_services.dart';
import 'package:om/widgets/settings_widgets/target_bottom_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const Color _bgCanvas = Color(0xFF0D1117);
  static const Color _surfaceCard = Color(0xFF161B22);
  static const Color _offWhite = Color(0xFFF5F2EB);
  static const Color _chantGold = Color(0xFFFFB01C);

  double _alertVolume = 0.5;
  double _backgroundVolume = 0.5;
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    _loadSoundLevel();
  }

  void _targetBottomSheet(BuildContext context, String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => TargetBottomSheet(),
    );
  }

  void _showSilentDurationDialer(BuildContext context, int initialSeconds) {
    Duration selectedDuration = Duration(
      seconds: initialSeconds > 0 ? initialSeconds : 600,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: _surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(color: Colors.white12),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Silent Meditation Duration',
                style: TextStyle(
                  color: _offWhite,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 190,
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    brightness: Brightness.dark,
                    textTheme: CupertinoTextThemeData(
                      pickerTextStyle: TextStyle(
                        color: _offWhite,
                        fontSize: 19,
                      ),
                    ),
                  ),
                  child: CupertinoTimerPicker(
                    mode: CupertinoTimerPickerMode.hms,
                    initialTimerDuration: selectedDuration,
                    onTimerDurationChanged: (Duration newDuration) {
                      selectedDuration = newDuration;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: _bgCanvas,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (selectedDuration.inSeconds > 0) {
                      // targetTimeNotifierProvider ka setter method call karo:
                      ref
                          .read(targetTimeNotifierProvider.notifier)
                          .setTargetTimeInSeconds(selectedDuration.inSeconds);
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text(
                    'Save Duration',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _loadSoundLevel() async {
    _prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _alertVolume = _prefs?.getDouble('alert_volume_level') ?? 0.5;
      _backgroundVolume = _prefs?.getDouble('background_volume_level') ?? 0.5;
    });
  }

  Future<void> _saveSoundLevel(String key, double volume) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setDouble(key, volume);
  }

  String _formatChantTarget(dynamic target) {
    if (target is int && target > 0) {
      return '$target chants';
    }
    return 'Not set';
  }

  String _formatSilentTarget(dynamic targetTime) {
    final int totalSeconds = targetTime is Duration
        ? targetTime.inSeconds
        : (targetTime is int ? targetTime : 0);

    if (totalSeconds <= 0) return 'Not set';

    final int hours = totalSeconds ~/ 3600;
    final int mins = (totalSeconds % 3600) ~/ 60;
    final int secs = totalSeconds % 60;

    final parts = <String>[];
    if (hours > 0) parts.add('$hours hr');
    if (mins > 0) parts.add('$mins min');
    if (secs > 0) parts.add('$secs sec');
    return parts.join(' ');
  }

  void _showVolumeSlider({
    required String title,
    required String playerMode,
    required String storageKey,
    required double initialVolume,
    required Color accentColor,
    required ValueChanged<double> onVolumeUpdated,
  }) {
    final playerNotifier = ref.read(soundPlayerProvider.notifier);
    playerNotifier.setPlayer(playerMode);

    double currentVolume = initialVolume;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx1, setDialogState) {
          return Dialog(
            backgroundColor: _surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Colors.white12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 18.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: _offWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${(currentVolume * 100).round()}%',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: accentColor,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: accentColor,
                      overlayColor: accentColor.withAlpha(40),
                    ),
                    child: Slider(
                      min: 0.0,
                      max: 1.0,
                      value: currentVolume,
                      onChanged: (newVolume) {
                        setDialogState(() {
                          currentVolume = newVolume;
                        });
                        onVolumeUpdated(newVolume);
                        playerNotifier.setVolume(newVolume * newVolume);
                      },
                      onChangeEnd: (finalVolume) {
                        _saveSoundLevel(storageKey, finalVolume);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingRow({
    required String label,
    String? subtitle,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    Color textColor = _offWhite,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      leading: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null
          ? Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            )
          : null,
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Colors.white38,
        size: 20,
      ),
      onTap: onTap,
    );
  }

  Widget _buildSectionGroup(String heading, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            heading,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Future<void> _confirmLogout() async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Colors.white12),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(
            color: _offWhite,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out? Your local practice history will stay saved on this device.',
          style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white60),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              backgroundColor: Colors.redAccent.withValues(alpha: 0.14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Logout',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    const storage = FlutterSecureStorage();
    await storage.delete(key: 'jwt_token');
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmDeleteAccount() async {
    int secondsLeft = 20;
    Timer? countdownTimer;
    bool timerStarted = false;

    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx1, setDialogState) {
          if (!timerStarted) {
            timerStarted = true;
            countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
              if (!ctx1.mounted) {
                t.cancel();
                return;
              }
              if (secondsLeft > 1) {
                setDialogState(() {
                  secondsLeft--;
                });
              } else {
                t.cancel();
                setDialogState(() {
                  secondsLeft = 0;
                });
              }
            });
          }

          final bool isUnlocked = secondsLeft == 0;

          return AlertDialog(
            backgroundColor: _surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.4)),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.redAccent,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Delete Account?',
                  style: TextStyle(
                    color: _offWhite,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            content: const Text(
              'This will permanently delete your account, cloud backups, and all local practice history on this device. This action cannot be undone.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  countdownTimer?.cancel();
                  Navigator.of(ctx).pop(false);
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.white60),
                ),
              ),
              TextButton(
                onPressed: isUnlocked
                    ? () {
                        countdownTimer?.cancel();
                        Navigator.of(ctx).pop(true);
                      }
                    : null,
                style: TextButton.styleFrom(
                  backgroundColor: isUnlocked
                      ? Colors.redAccent.withValues(alpha: 0.18)
                      : Colors.white10,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  isUnlocked
                      ? 'Delete Forever'
                      : 'Delete Forever (${secondsLeft}s)',
                  style: TextStyle(
                    color: isUnlocked ? Colors.redAccent : Colors.white38,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    countdownTimer?.cancel();

    if (shouldDelete != true || !mounted) return;

    // Show loading spinner while deleting account on backend
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Colors.redAccent),
      ),
    );

    const storage = FlutterSecureStorage();
    try {
      await AuthService().deleteAccount();

      // Wipe ALL local SharedPreferences, Riverpod memory state, and secure storage
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.clear();
      await storage.deleteAll();
      appResetNotifier.value++;

      if (!mounted) return;
      Navigator.of(context).pop(); // Close loading dialog
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _surfaceCard,
          content: const Text(
            'Could not delete account right now. Check your internet and try again.',
            style: TextStyle(color: _offWhite),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final backgroundSound = ref.read(backgroundSoundNotifierProvider.notifier);
    final alertSound = ref.read(alertSoundNotifierProvider.notifier);

    final dynamic chantTarget = ref.watch(targetNotifierProvider);
    final dynamic silentTarget = ref.watch(targetTimeNotifierProvider);
    final Sound? chosenBgSound = ref.watch(backgroundSoundNotifierProvider);
    final Sound? chosenAlertSound = ref.watch(alertSoundNotifierProvider);

    return SafeArea(
      child: Scaffold(
        backgroundColor: _bgCanvas,
        appBar: AppBar(
          backgroundColor: _surfaceCard,
          foregroundColor: _offWhite,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: Colors.white12),
          ),
          iconTheme: const IconThemeData(color: _offWhite),
          title: const Text(
            'Settings',
            style: TextStyle(color: _offWhite, fontWeight: FontWeight.w600),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          children: [
            _buildSectionGroup('PRACTICE TARGETS', [
              _buildSettingRow(
                label: 'Chanting target set',
                subtitle: _formatChantTarget(chantTarget),
                icon: FontAwesomeIcons.om,
                iconColor: _chantGold,
                onTap: () => _targetBottomSheet(context, 'chanting'),
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Silent meditation target set',
                subtitle: _formatSilentTarget(silentTarget),
                icon: Icons.light_mode_rounded,
                iconColor: Colors.cyanAccent,
                onTap: () {
                  final int currentSecs = silentTarget is Duration
                      ? silentTarget.inSeconds
                      : (silentTarget is int ? silentTarget : 0);
                  _showSilentDurationDialer(context, currentSecs);
                },
              ),
            ]),
            const SizedBox(height: 18),

            _buildSectionGroup('SOUND & AUDIO', [
              _buildSettingRow(
                label: 'Volume of alert sound',
                subtitle: '${(_alertVolume * 100).round()}%',
                icon: Icons.notifications_active_outlined,
                iconColor: _chantGold,
                onTap: () {
                  _showVolumeSlider(
                    title: 'Alert Volume',
                    playerMode: 'alert sound',
                    storageKey: 'alert_volume_level',
                    initialVolume: _alertVolume,
                    accentColor: _chantGold,
                    onVolumeUpdated: (val) {
                      setState(() => _alertVolume = val);
                    },
                  );
                },
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Volume of background sound',
                subtitle: '${(_backgroundVolume * 100).round()}%',
                icon: Icons.graphic_eq_rounded,
                iconColor: Colors.cyanAccent,
                onTap: () {
                  _showVolumeSlider(
                    title: 'Background Volume',
                    playerMode: 'background sound',
                    storageKey: 'background_volume_level',
                    initialVolume: _backgroundVolume,
                    accentColor: Colors.cyanAccent,
                    onVolumeUpdated: (val) {
                      setState(() => _backgroundVolume = val);
                    },
                  );
                },
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Set background sound',
                subtitle: chosenBgSound?.name ?? 'Default',
                icon: Icons.library_music_outlined,
                iconColor: Colors.blueAccent,
                onTap: () async {
                  final sound = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          const SoundPickerScreen(title: 'background sound'),
                    ),
                  );
                  if (sound != null) {
                    backgroundSound.setSound(sound);
                  }
                },
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Set alert sound',
                subtitle: chosenAlertSound?.name ?? 'Default',
                icon: Icons.alarm_rounded,
                iconColor: Colors.deepPurpleAccent,
                onTap: () async {
                  final sound = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          const SoundPickerScreen(title: 'alert sound'),
                    ),
                  );
                  if (sound != null) {
                    alertSound.setSound(sound);
                  }
                },
              ),
            ]),
            const SizedBox(height: 18),

            _buildSectionGroup('APP & ACCOUNT', [
              _buildSettingRow(
                label: 'About & Privacy',
                icon: FontAwesomeIcons.circleInfo,
                iconColor: Colors.lightBlueAccent,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AboutScreen(),
                    ),
                  );
                },
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Logout',
                icon: Icons.logout_rounded,
                iconColor: Colors.orangeAccent,
                textColor: _offWhite,
                onTap: _confirmLogout,
              ),
              const Divider(color: Colors.white10, height: 1),
              _buildSettingRow(
                label: 'Delete Account',
                icon: Icons.delete_forever_rounded,
                iconColor: Colors.redAccent,
                textColor: Colors.redAccent,
                onTap: _confirmDeleteAccount,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
