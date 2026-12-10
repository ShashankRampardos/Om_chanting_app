import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:om/models/sound.dart';

class SoundsDownloadsState extends StateNotifier<Map<int, bool>> {
  SoundsDownloadsState() : super({});

  final Map<int, http.Client> _activeClients = {};
  final Set<int> _cancelledIds = {};

  /// Registers fetched sounds and marks any already-saved files on disk as downloaded
  Future<void> initSounds(List<Sound> sounds) async {
    final currentMap = {...state};
    for (final sound in sounds) {
      if (currentMap[sound.id] == true) continue;

      if (sound.localPreviewPath.isNotEmpty &&
          await File(sound.localPreviewPath).exists()) {
        currentMap[sound.id] = true;
      } else {
        currentMap[sound.id] = false;
      }
    }
    state = currentMap;
  }

  /// Aborts an ongoing download and cleans up partial file data
  void cancelDownload(int soundId) {
    _cancelledIds.add(soundId);
    _activeClients[soundId]?.close();
    _activeClients.remove(soundId);
  }

  /// Streams audio directly to disk so tracks don't hit whole-file timeouts
  Future<bool> _streamUrlToFile(
    int soundId,
    String url,
    File targetFile,
  ) async {
    final client = http.Client();
    _activeClients[soundId] = client;
    IOSink? sink;

    try {
      final request = http.Request('GET', Uri.parse(url))
        ..headers['User-Agent'] = 'OmMeditationApp/1.0'
        ..headers['Accept'] = 'audio/mpeg, audio/*;q=0.9, */*;q=0.8';

      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 15));

      if (streamedResponse.statusCode != 200) {
        debugPrint(
          'CDN returned status ${streamedResponse.statusCode} for $url',
        );
        return false;
      }

      sink = targetFile.openWrite();
      int bytesReceived = 0;

      await for (final chunk in streamedResponse.stream.timeout(
        const Duration(seconds: 15),
      )) {
        if (_cancelledIds.contains(soundId)) {
          throw Exception('Download cancelled by user');
        }
        sink.add(chunk);
        bytesReceived += chunk.length;
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (bytesReceived == 0 || _cancelledIds.contains(soundId)) {
        if (await targetFile.exists()) await targetFile.delete();
        return false;
      }

      debugPrint(
        'Downloaded ${(bytesReceived / 1024).toStringAsFixed(1)} KB -> ${targetFile.path}',
      );
      return true;
    } catch (e) {
      debugPrint('Stream download stopped ($url): $e');
      if (sink != null) {
        await sink.close();
      }
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      return false;
    } finally {
      _activeClients.remove(soundId);
      client.close();
    }
  }

  Future<void> downloadSound(Sound s) async {
    if (s.localPreviewPath.isEmpty) {
      throw Exception('Local preview path is empty for sound ${s.id}');
    }

    _cancelledIds.remove(s.id);
    final file = File(s.localPreviewPath);
    final lqUrl = s.previewUrl.replaceFirst('-hq.mp3', '-lq.mp3');

    for (int attempt = 1; attempt <= 3; attempt++) {
      if (_cancelledIds.contains(s.id)) {
        _cancelledIds.remove(s.id);
        return;
      }

      debugPrint('Downloading LQ sound ${s.id} (attempt $attempt): $lqUrl');
      final success = await _streamUrlToFile(s.id, lqUrl, file);

      if (_cancelledIds.contains(s.id)) {
        _cancelledIds.remove(s.id);
        return;
      }

      if (success) {
        state = {...state, s.id: true};
        return;
      }

      if (attempt < 3) {
        await Future.delayed(const Duration(seconds: 1));
      }
    }

    throw Exception('Failed to download LQ preview from Freesound CDN');
  }

  @override
  void dispose() {
    for (final client in _activeClients.values) {
      client.close();
    }
    _activeClients.clear();
    super.dispose();
  }
}

final soundsDownloadsStateProvider =
    StateNotifierProvider<SoundsDownloadsState, Map<int, bool>>(
      (ref) => SoundsDownloadsState(),
    );
