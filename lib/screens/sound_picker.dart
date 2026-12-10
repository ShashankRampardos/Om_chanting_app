import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:om/models/sound.dart';
import 'package:om/providers/alert_sound.dart';
import 'package:om/providers/bg_sound.dart';
import 'package:om/providers/player.dart';
import 'package:om/providers/sounds_downloads_state.dart';

class SoundPickerScreen extends ConsumerStatefulWidget {
  const SoundPickerScreen({super.key, required this.title});

  final String title;

  @override
  ConsumerState<SoundPickerScreen> createState() => _SoundPickerScreenState();
}

class _SoundPickerScreenState extends ConsumerState<SoundPickerScreen> {
  static const Color _bgCanvas = Color(0xFF0D1117);
  static const Color _surfaceCard = Color(0xFF161B22);
  static const Color _offWhite = Color(0xFFF5F2EB);
  static const Color _chantGold = Color(0xFFFFB01C);

  // TODO: Move this API key to your Go backend proxy when refactoring backend services
  final String _apiKey = 'pWSR0sapWqgLcZcAkTj1OdCmFjlwdBjJOXMn5c2O';
  final List<Sound> _sounds = [];
  bool _isLoading = true;
  bool _isConnectionLost = false;

  Future<void> _callApiAndFetchSounds() async {
    setState(() {
      _isLoading = true;
      _isConnectionLost = false;
    });

    final bool isAlert = widget.title.toLowerCase().contains('alert');

    final String searchQuery = isAlert
        ? 'bowl,bell,chime,gong'
        : 'rain,ambient,ocean,river,flute';

    final String filter = isAlert
        ? 'duration:[1 TO 25]'
        : 'duration:[60 TO 280]';

    Uri buildUri(String query) =>
        Uri.https('freesound.org', '/apiv2/search/text/', {
          'query': query,
          'filter': filter,
          'fields': 'id,name,previews,download',
          'sort': 'downloads_desc',
          'page_size': '50',
        });

    try {
      var response = await http
          .get(
            buildUri(searchQuery),
            headers: {'Authorization': 'Token $_apiKey'},
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Request timed out'),
          );

      if (response.statusCode != 200) {
        throw Exception('Freesound API error: ${response.statusCode}');
      }

      Map<String, dynamic> jsonData = json.decode(response.body);
      List<dynamic> results = jsonData['results'] ?? [];

      // Fallback to a single-keyword query if combined query returns 0 items
      if (results.isEmpty && !isAlert) {
        response = await http
            .get(
              buildUri('ambient'),
              headers: {'Authorization': 'Token $_apiKey'},
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          jsonData = json.decode(response.body);
          results = jsonData['results'] ?? [];
        }
      }

      debugPrint('Freesound (${widget.title}) fetched ${results.length} items');

      final List<Sound> fetchedSounds = [];
      for (final item in results) {
        final sound = await Sound.fromJsonWithPaths(item);
        if (sound != null) {
          fetchedSounds.add(sound);
        }
      }

      if (!mounted) return;

      // Register sounds in providers BEFORE rebuilding UI (and check existing files on disk)
      await ref
          .read(soundsDownloadsStateProvider.notifier)
          .initSounds(fetchedSounds);
      ref.read(soundPlayerProvider.notifier).initSounds(fetchedSounds);

      if (!mounted) return;
      setState(() {
        _sounds
          ..clear()
          ..addAll(fetchedSounds);
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('Error fetching sounds: $e\n$st');
      if (!mounted) return;
      setState(() {
        _isConnectionLost = true;
        _isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(soundPlayerProvider.notifier).setPlayer(widget.title);
      _callApiAndFetchSounds();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isAlert = widget.title.toLowerCase().contains('alert');
    final Color accentColor = isAlert ? _chantGold : Colors.cyanAccent;
    final String formattedTitle = isAlert ? 'Alert Sound' : 'Background Sound';

    final Sound? chosenAlertSound = ref.watch(alertSoundNotifierProvider);
    final Sound? chosenBgSound = ref.watch(backgroundSoundNotifierProvider);
    final Sound? activeChosenSound = isAlert ? chosenAlertSound : chosenBgSound;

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
          title: Text(
            formattedTitle,
            style: const TextStyle(
              color: _offWhite,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              ref.read(soundPlayerProvider.notifier).stop(null);
            }
          },
          child: _isConnectionLost
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          color: Colors.white38,
                          size: 44,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Connection lost. Please check your internet and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _callApiAndFetchSounds,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentColor,
                            foregroundColor: _bgCanvas,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 19),
                          label: const Text(
                            'Retry',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _isLoading
              ? Center(
                  child: SizedBox(
                    height: 44,
                    width: 44,
                    child: CircularProgressIndicator(
                      color: accentColor,
                      strokeWidth: 3,
                    ),
                  ),
                )
              : _sounds.isEmpty
              ? const Center(
                  child: Text(
                    'No sounds found.',
                    style: TextStyle(color: Colors.white60, fontSize: 15),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      color: _surfaceCard.withValues(alpha: 0.6),
                      child: const Text(
                        'Download a sound to preview it, then tap the card to select.',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                        itemCount: _sounds.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          return SoundCard(
                            sound: _sounds[index],
                            chosenSound: activeChosenSound,
                            accentColor: accentColor,
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class SoundCard extends ConsumerStatefulWidget {
  const SoundCard({
    super.key,
    required this.sound,
    this.chosenSound,
    required this.accentColor,
  });

  final Sound sound;
  final Sound? chosenSound;
  final Color accentColor;

  @override
  ConsumerState<SoundCard> createState() => _SoundCardState();
}

class _SoundCardState extends ConsumerState<SoundCard> {
  static const Color _surfaceCard = Color(0xFF161B22);
  static const Color _offWhite = Color(0xFFF5F2EB);

  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    final bool isPlaying =
        ref.watch(soundPlayerProvider)[widget.sound.id] ?? false;
    final soundPlayerNotifier = ref.read(soundPlayerProvider.notifier);

    final bool isDownloaded =
        ref.watch(soundsDownloadsStateProvider)[widget.sound.id] ?? false;
    final downloadNotifier = ref.read(soundsDownloadsStateProvider.notifier);

    final bool isSelected = widget.sound.id == widget.chosenSound?.id;

    return Material(
      color: isSelected
          ? widget.accentColor.withValues(alpha: 0.12)
          : _surfaceCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (isDownloaded) {
            soundPlayerNotifier.stop(null);
            Navigator.of(context).pop(widget.sound);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? widget.accentColor.withValues(alpha: 0.65)
                  : Colors.white12,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              // Leading status icon
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? widget.accentColor.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : (isDownloaded
                            ? Icons.music_note_rounded
                            : Icons.cloud_download_outlined),
                  size: 19,
                  color: isSelected
                      ? widget.accentColor
                      : (isDownloaded ? Colors.white70 : Colors.white38),
                ),
              ),
              const SizedBox(width: 12),

              // Sound Name & Status Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.sound.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected
                            ? _offWhite
                            : Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isSelected
                          ? 'Selected'
                          : (isDownloaded
                                ? 'Downloaded • Tap to apply'
                                : 'Tap download icon to preview'),
                      style: TextStyle(
                        color: isSelected ? widget.accentColor : Colors.white38,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Action Button (Download / Cancel / Play-Stop)
              _isDownloading
                  ? IconButton(
                      tooltip: 'Cancel download',
                      onPressed: () {
                        downloadNotifier.cancelDownload(widget.sound.id);
                        setState(() => _isDownloading = false);
                      },
                      icon: SizedBox(
                        height: 28,
                        width: 28,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: widget.accentColor,
                            ),
                            const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: _offWhite,
                            ),
                          ],
                        ),
                      ),
                    )
                  : IconButton(
                      tooltip: isDownloaded
                          ? (isPlaying ? 'Stop preview' : 'Play preview')
                          : 'Download sound',
                      style: IconButton.styleFrom(
                        backgroundColor: isDownloaded
                            ? widget.accentColor.withValues(alpha: 0.14)
                            : Colors.white.withValues(alpha: 0.06),
                      ),
                      onPressed: isDownloaded
                          ? () {
                              if (isPlaying) {
                                soundPlayerNotifier.stop(widget.sound.id);
                              } else {
                                soundPlayerNotifier.play(
                                  widget.sound.localPreviewPath,
                                  widget.sound.id,
                                );
                              }
                            }
                          : () async {
                              setState(() => _isDownloading = true);
                              try {
                                await downloadNotifier.downloadSound(
                                  widget.sound,
                                );
                              } catch (e, st) {
                                debugPrint('Download stopped/failed: $e\n$st');
                              } finally {
                                if (mounted) {
                                  setState(() => _isDownloading = false);
                                }
                              }
                            },
                      icon: Icon(
                        isDownloaded
                            ? (isPlaying
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded)
                            : Icons.download_rounded,
                        color: isDownloaded
                            ? widget.accentColor
                            : Colors.white70,
                        size: 21,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
