import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:om/models/omDetectionState.dart';
import 'package:om/providers/alert_sound.dart';
import 'package:om/providers/omDetectionController.dart';
import 'package:om/providers/player.dart';
import 'package:om/providers/session_provider.dart';
import 'package:om/providers/target.dart';

class OmApp extends ConsumerStatefulWidget {
  const OmApp({super.key});
  @override
  ConsumerState<OmApp> createState() => _OmAppState();
}

class _OmAppState extends ConsumerState<OmApp> {
  static const double _dialSize = 151.0;
  static const Color _offWhiteRing = Color(0xFFF5F2EB);
  static const Color _activeGold = Color.fromARGB(255, 255, 176, 28);

  final GlobalKey _containerKey = GlobalKey();
  Offset position = Offset.zero;
  bool _hasInitializedPosition = false;
  bool targetMatched = false;
  DateTime? _sessionStartTime;

  @override
  void initState() {
    super.initState();

    final omCtrl = ref.read(omDetectionControllerProvider.notifier);
    Future.microtask(() async {
      await omCtrl.start();
      _sessionStartTime = DateTime.now();
      if (!mounted) return;
      setState(() {});
    });
  }

  void _saveCurrentChantingSession(int count) {
    if (count <= 0) return;

    final int elapsedSeconds = _sessionStartTime != null
        ? DateTime.now().difference(_sessionStartTime!).inSeconds
        : count * 5;

    ref
        .read(sessionProvider.notifier)
        .recordSession(
          mode: 'chanting',
          chantCount: count,
          durationSeconds: elapsedSeconds > 0 ? elapsedSeconds : count * 5,
        );

    _sessionStartTime = DateTime.now();
  }

  Offset _getCenterOffset(BoxConstraints constraints) {
    final double centerX = (constraints.maxWidth - _dialSize) / 2;
    final double centerY = (constraints.maxHeight - _dialSize) / 2;
    return Offset(
      centerX.clamp(0.0, double.infinity),
      centerY.clamp(0.0, double.infinity),
    );
  }

  @override
  Widget build(BuildContext ctx) {
    final alertSound = ref.watch(alertSoundNotifierProvider);
    final playerNotifier = ref.read(soundPlayerProvider.notifier);

    final omCtrl = ref.read(omDetectionControllerProvider.notifier);
    final omState = ref.watch(omDetectionControllerProvider);

    ref.listen<OmDetectionState>(omDetectionControllerProvider, (prev, next) {
      final target = ref.read(targetNotifierProvider);
      final currentAlertSound = ref.read(alertSoundNotifierProvider);

      if (target > 0 && next.omCount >= target && !targetMatched) {
        // 1. Lock immediately so listener cannot re-trigger
        targetMatched = true;
        final int completedChants = next.omCount;
        setState(() {});

        // 2. Save session, stop mic/detection cleanly, and play alert sound
        Future.microtask(() async {
          _saveCurrentChantingSession(completedChants);
          omCtrl.stop();
          omCtrl.resetCount();

          if (currentAlertSound != null && mounted) {
            final pNotifier = ref.read(soundPlayerProvider.notifier);
            pNotifier.setPlayer('alert sound');
            await pNotifier.play(
              currentAlertSound.localPreviewPath,
              currentAlertSound.id,
            );
          }
        });
      }
    });

    final bool isGlowing = omState.isDetected || targetMatched;

    // Cache inner child so ValueListenableBuilder never rebuilds text or icons
    final Widget innerDialContent = targetMatched
        ? (alertSound == null
              ? TextButton(
                  onPressed: () {
                    setState(() {
                      targetMatched = false;
                      _sessionStartTime = DateTime.now();
                    });
                    omCtrl.start();
                  },
                  child: Text(
                    'Tap here to restart (no sound selected to play)',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : Opacity(
                  opacity: 0.8,
                  child: IconButton(
                    onPressed: () {
                      playerNotifier.stop(alertSound.id);
                      setState(() {
                        targetMatched = false;
                        _sessionStartTime = DateTime.now();
                      });
                      omCtrl.start();
                    },
                    icon: const Icon(Icons.stop_rounded, size: 84),
                  ),
                ))
        : Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const CountDisplayIcon(icon: Icons.add),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const CountDisplayIcon(icon: Icons.restore),
                  Text(
                    omState.isRecording ? '${omState.omCount}' : 'Mic off',
                    textAlign: TextAlign.center,
                    style:
                        (omState.isRecording
                                ? Theme.of(context).textTheme.displaySmall
                                : Theme.of(context).textTheme.headlineSmall)!
                            .copyWith(
                              color: _offWhiteRing.withAlpha(235),
                              fontWeight: FontWeight.bold,
                            ),
                  ),
                  CountDisplayIcon(
                    icon: omState.isStreamActive
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                ],
              ),
              const CountDisplayIcon(icon: Icons.remove),
            ],
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_hasInitializedPosition &&
            constraints.maxWidth > 0 &&
            constraints.maxHeight > 0) {
          position = _getCenterOffset(constraints);
          _hasInitializedPosition = true;
        }

        final double maxX = (constraints.maxWidth - _dialSize).clamp(
          0.0,
          double.infinity,
        );
        final double maxY = (constraints.maxHeight - _dialSize).clamp(
          0.0,
          double.infinity,
        );

        return Stack(
          children: [
            Positioned(
              left: position.dx,
              top: position.dy,
              child: GestureDetector(
                onDoubleTap: () {
                  setState(() {
                    position = _getCenterOffset(constraints);
                  });
                },
                onPanUpdate: (details) {
                  setState(() {
                    position = Offset(
                      (position.dx + details.delta.dx).clamp(0.0, maxX),
                      (position.dy + details.delta.dy).clamp(0.0, maxY),
                    );
                  });
                },
                onTapDown: (TapDownDetails detail) {
                  final boxSize = _containerKey.currentContext?.size;
                  if (boxSize == null) return;

                  final radius = boxSize.width / 2;
                  final local = detail.localPosition;
                  final center = Offset(radius, radius);
                  final dx = local.dx - center.dx;
                  final dy = local.dy - center.dy;
                  final boundaryValue = radius * 0.666666667; // 60/90
                  final levelValue = radius * 0.111111111; // 10/90

                  if (!targetMatched) {
                    if (dx <= -boundaryValue && (dy >= -10 && dy <= 10)) {
                      _saveCurrentChantingSession(omState.omCount);
                      omCtrl.resetCount(); // Left
                    } else if (dx >= boundaryValue &&
                        (dy >= -levelValue && dy <= levelValue)) {
                      final started = omCtrl.togglePausePlay(); // Right
                      if (started && omState.omCount == 0) {
                        _sessionStartTime = DateTime.now();
                      }
                    } else if (dy >= boundaryValue &&
                        (dx >= -levelValue && dx <= levelValue)) {
                      omCtrl.decrementCount(); // Bottom
                    } else if (dy <= -boundaryValue &&
                        (dx >= -levelValue && dx <= levelValue)) {
                      if (omState.omCount == 0) {
                        _sessionStartTime = DateTime.now();
                      }
                      omCtrl.incrementCount(); // Top
                    }
                  }
                },
                child: ValueListenableBuilder<double>(
                  valueListenable: omCtrl.glowIntensity,
                  builder: (context, intensity, child) {
                    final double pulse = targetMatched ? 1.0 : intensity;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOut,
                      width: _dialSize,
                      height: _dialSize,
                      key: _containerKey,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isGlowing ? _activeGold : _offWhiteRing,
                          width: isGlowing ? 3.5 + (pulse * 2.5) : 3.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isGlowing
                                ? _activeGold.withAlpha(
                                    80 + (pulse * 95).round(),
                                  )
                                : _offWhiteRing.withAlpha(80),
                            spreadRadius: isGlowing ? 12 + (pulse * 18) : 12,
                            blurRadius: isGlowing ? 18 + (pulse * 22) : 18,
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: innerDialContent,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class CountDisplayIcon extends StatelessWidget {
  const CountDisplayIcon({super.key, required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Icon(size: 27, color: const Color.fromARGB(255, 255, 175, 69), icon);
  }
}
