import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:om/models/sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SoundPlayerState extends StateNotifier<Map<int, bool>> {
  SoundPlayerState() : super({}) {
    _listenToCompletion(alertPlayer);
    _listenToCompletion(backgroundPlayer);
    _initLoopModes();
    _loadSavedVolumes();
  }

  final AudioPlayer alertPlayer = AudioPlayer();
  final AudioPlayer backgroundPlayer = AudioPlayer();

  String? playerInfo;
  AudioPlayer? player;
  int? _activeSoundId;
  StreamSubscription<PlayerState>? _alertSub;
  StreamSubscription<PlayerState>? _bgSub;

  Future<void> _initLoopModes() async {
    await alertPlayer.setLoopMode(LoopMode.off);
    await backgroundPlayer.setLoopMode(LoopMode.one);
  }

  Future<void> _loadSavedVolumes() async {
    final prefs = await SharedPreferences.getInstance();
    final alertVol = prefs.getDouble('alert_volume_level') ?? 0.5;
    final bgVol = prefs.getDouble('background_volume_level') ?? 0.5;
    await alertPlayer.setVolume(alertVol * alertVol);
    await backgroundPlayer.setVolume(bgVol * bgVol);
  }

  /// Automatically resets the play button icon when a non-looping audio track finishes
  void _listenToCompletion(AudioPlayer targetPlayer) {
    final sub = targetPlayer.playerStateStream.listen((playerState) {
      if (playerState.processingState == ProcessingState.completed) {
        if (_activeSoundId != null) {
          state = {...state, _activeSoundId!: false};
          _activeSoundId = null;
        }
      }
    });

    if (targetPlayer == alertPlayer) {
      _alertSub = sub;
    } else {
      _bgSub = sub;
    }
  }

  bool isPlaying() => player?.playing ?? false;

  void initSounds(List<Sound> sounds) {
    final currentMap = {...state};
    for (final sound in sounds) {
      currentMap[sound.id] = currentMap[sound.id] ?? false;
    }
    state = currentMap;
  }

  void setPlayer(String? mode) {
    if (mode == null || mode == 'alert sound') {
      player = alertPlayer;
      playerInfo = mode ?? 'alert player';
    } else if (mode == 'background sound') {
      player = backgroundPlayer;
      playerInfo = 'background sound';
    }
  }

  String getPlayerInfo() => playerInfo ?? 'no player';

  void setPlayerInfo(String info) {
    playerInfo = info;
  }

  void setVolume(double volume) {
    player?.setVolume(volume);
  }

  Future<void> play(String filePath, int soundId) async {
    player ??= alertPlayer;

    try {
      // Stop any currently playing sound on this channel first
      await stop(null);

      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('File does not exist at path: $filePath');
        return;
      }

      await player!.setLoopMode(
        player == backgroundPlayer ? LoopMode.one : LoopMode.off,
      );
      await player!.setFilePath(filePath);
      _activeSoundId = soundId;
      state = {...state, soundId: true};

      unawaited(player!.play());
    } catch (e, st) {
      debugPrint('Error playing sound: $e\n$st');
      _activeSoundId = null;
      state = {...state, soundId: false};
    }
  }

  Future<void> stop(int? soundId) async {
    final targetPlayer = player ?? alertPlayer;
    final int? idToReset = soundId ?? _activeSoundId;

    try {
      if (targetPlayer.playing) {
        await targetPlayer.stop();
      }
    } catch (e, st) {
      debugPrint('Error stopping sound: $e\n$st');
    } finally {
      _activeSoundId = null;
      if (idToReset != null && mounted) {
        state = {...state, idToReset: false};
      }
    }
  }

  @override
  void dispose() {
    _alertSub?.cancel();
    _bgSub?.cancel();
    alertPlayer.dispose();
    backgroundPlayer.dispose();
    super.dispose();
  }
}

final soundPlayerProvider =
    StateNotifierProvider<SoundPlayerState, Map<int, bool>>(
      (ref) => SoundPlayerState(),
    );
