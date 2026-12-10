import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:om/providers/alert_sound.dart';
import 'package:om/providers/player.dart';
import 'package:om/providers/session_provider.dart';
import 'package:om/providers/target_time.dart';
import 'package:om/providers/timer.dart';

class MeditationApp extends ConsumerStatefulWidget {
  const MeditationApp({super.key});
  @override
  ConsumerState<MeditationApp> createState() => _MeditationAppState();
}

class _MeditationAppState extends ConsumerState<MeditationApp> {
  static const double _dialSize = 151.0;
  static const Color _offWhiteRing = Color(0xFFF5F2EB);
  static const Color _activeCyan = Colors.cyanAccent;

  final GlobalKey _containerKey = GlobalKey();
  Offset position = Offset.zero;
  bool _hasInitializedPosition = false;
  bool isTimerRunning = false;
  bool targetMatched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(timerProvider.notifier)
          .initializeTimer(ref.read(targetTimeNotifierProvider));
    });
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
    final targetTime = ref.watch(targetTimeNotifierProvider);

    final alertSound = ref.watch(alertSoundNotifierProvider);
    final playerNotifier = ref.watch(soundPlayerProvider.notifier);

    final runningTime = ref.watch(timerProvider);
    final runningTimeNotifier = ref.watch(timerProvider.notifier);

    ref.listen<int>(timerProvider, (prev, next) {
      if (next == 0 && !targetMatched) {
        setState(() {
          targetMatched = true;
          isTimerRunning = false;
        });

        // Persist completed silent meditation session (offline-first)
        if (targetTime > 0) {
          ref
              .read(sessionProvider.notifier)
              .recordSession(
                mode: 'silent',
                chantCount: 0,
                durationSeconds: targetTime,
              );
        }

        if (alertSound != null) {
          final pNotifier = ref.read(soundPlayerProvider.notifier);
          pNotifier.setPlayer('alert sound');
          pNotifier.play(alertSound.localPreviewPath, alertSound.id);
        }
        runningTimeNotifier.reset(targetTime);
      }
    });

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
                      // Save partial session if user meditated >= 10s before resetting
                      final elapsed = targetTime - runningTime;
                      if (isTimerRunning && elapsed >= 10) {
                        ref
                            .read(sessionProvider.notifier)
                            .recordSession(
                              mode: 'silent',
                              chantCount: 0,
                              durationSeconds: elapsed,
                            );
                      }

                      runningTimeNotifier.reset(targetTime); // Left
                      setState(() {
                        isTimerRunning = false;
                      });
                    } else if (dx >= boundaryValue &&
                        (dy >= -levelValue && dy <= levelValue)) {
                      if (isTimerRunning) {
                        runningTimeNotifier.stop();
                        setState(() {
                          isTimerRunning = false;
                        });
                      } else {
                        runningTimeNotifier.start();
                        setState(() {
                          isTimerRunning = true;
                        });
                      } // Right
                    } else if (dy >= boundaryValue &&
                        (dx >= -levelValue && dx <= levelValue)) {
                      runningTimeNotifier.decrement(); // Bottom
                    } else if (dy <= -boundaryValue &&
                        (dx >= -levelValue && dx <= levelValue)) {
                      runningTimeNotifier.increment(); // Top
                    }
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  width: _dialSize,
                  height: _dialSize,
                  key: _containerKey,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: targetMatched ? _activeCyan : _offWhiteRing,
                      width: targetMatched ? 4.5 : 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: targetMatched
                            ? _activeCyan.withAlpha(110)
                            : _offWhiteRing.withAlpha(80),
                        spreadRadius: targetMatched ? 20 : 12,
                        blurRadius: targetMatched ? 24 : 18,
                      ),
                    ],
                  ),
                  child: targetMatched
                      ? (alertSound == null
                            ? TextButton(
                                onPressed: () {
                                  setState(() {
                                    runningTimeNotifier.reset(targetTime);
                                    playerNotifier.stop(null);
                                    targetMatched = false;
                                    isTimerRunning = false;
                                  });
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
                                    runningTimeNotifier.reset(targetTime);
                                    playerNotifier.stop(alertSound.id);
                                    setState(() {
                                      targetMatched = false;
                                      isTimerRunning = false;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.stop_rounded,
                                    size: 84,
                                  ),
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
                                  isTimerRunning
                                      ? '${(runningTime ~/ 60).toString().padLeft(2, '0')}:${((runningTime > targetTime ? 0 : runningTime) % 60).toString().padLeft(2, '0')}'
                                      : 'Start now',
                                  textAlign: TextAlign.center,
                                  style:
                                      (isTimerRunning
                                              ? Theme.of(
                                                  context,
                                                ).textTheme.headlineMedium
                                              : Theme.of(
                                                  context,
                                                ).textTheme.titleMedium)!
                                          .copyWith(
                                            color: _offWhiteRing.withAlpha(235),
                                            fontWeight: FontWeight.bold,
                                          ),
                                ),
                                CountDisplayIcon(
                                  icon: isTimerRunning
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                ),
                              ],
                            ),
                            const CountDisplayIcon(icon: Icons.remove),
                          ],
                        ),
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
    return Icon(size: 27, color: Colors.cyanAccent, icon);
  }
}
