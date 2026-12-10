import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_audio_capture/flutter_audio_capture.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:om/models/omDetectionState.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:yin_pitch_ffi/yin_pitch_ffi.dart';

/// ============================================================================
/// OM & BHRAMARI PRANAYAMA DETECTION CONTROLLER
/// ============================================================================
class OmDetectionController extends AutoDisposeNotifier<OmDetectionState> {
  final FlutterAudioCapture _audioCapture = FlutterAudioCapture();
  static const MethodChannel _channel = MethodChannel('native_audio');

  /// Native C/FFI YIN pitch engine that extracts frequency (Hz), clarity, and RMS
  late final YinPitchEngine _yinEngine;

  /// Isolated UI glow notifier (0.0 to 1.0) — prevents full widget tree rebuilds
  final ValueNotifier<double> glowIntensity = ValueNotifier<double>(0.0);

  // ---------------------------------------------------------------------------
  // 1. VOCAL PITCH & CLARITY THRESHOLDS
  // ---------------------------------------------------------------------------
  static const double _minVocalFreq = 75.0;
  static const double _maxVocalFreq = 450.0;
  static const double _startMinClarity = 0.85;
  static const double _fadeMinClarity = 0.80;
  static const double _maxPitchSpreadHz = 15.0;

  // ---------------------------------------------------------------------------
  // 2. CHANT DURATION & FADE-OUT PARAMETERS (MILLISECONDS)
  // ---------------------------------------------------------------------------
  static const int _minChantDurationMs = 3000;
  static const int _minSoftTailDurationMs = 200;
  static const double _softTailRmsRatio = 0.65;
  static const double _tailResetRmsRatio = 0.80;

  // ---------------------------------------------------------------------------
  // 3. SILENCE, LIP-CLOSURE & CPU LAG PROTECTION
  // ---------------------------------------------------------------------------
  static const int _endSilenceDurationMs = 2000;
  static const int _maxLipTransitionMs = 350;
  static const int _maxFrameDeltaMs = 250;

  // ---------------------------------------------------------------------------
  // 4. RUNTIME AUDIO & STATE TRACKING VARIABLES
  // ---------------------------------------------------------------------------
  int _sampleRate = 44100;
  double _noiseFloorRms = 0.004;

  double _lastFreq = 0.0;
  double _lastClarity = 0.0;
  double _lastRms = 0.0;

  // Smoothing & throttling state for visual glow
  double _smoothedRms = 0.0;
  int _lastGlowEmitMs = 0;

  int? _chantStartTimeMs;
  int? _silenceStartTimeMs;
  int? _lastVocalTimestampMs;

  final List<double> _recentPitches = [];
  double? _fourthSecRms;
  int _softTailDurationMs = 0;
  double _lastVocalRms = 0.0;

  @override
  OmDetectionState build() {
    _yinEngine = YinPitchEngine(maxChunkSize: 8192)
      ..configure(
        sampleRate: _sampleRate,
        frameSize: 2048,
        hopSize: 512,
        minFreq: 55.0,
        maxFreq: 380.0,
        yinThreshold: 0.14,
        smoothingWindow: 5,
      );

    ref.onDispose(() {
      _audioCapture.stop();
      _yinEngine.dispose();
      glowIntensity.dispose();
    });

    return OmDetectionState.initial;
  }

  /// Initializes the microphone stream and aligns YIN with the device's native sample rate
  Future<void> start() async {
    if (state.isStreamActive) return;
    state = state.copyWith(isStreamActive: true);

    await _audioCapture.init();
    try {
      final rate = await _channel.invokeMethod<int>('getSampleRate');
      if (rate != null && rate != _sampleRate) {
        _sampleRate = rate;
        _yinEngine.configure(
          sampleRate: _sampleRate,
          frameSize: 2048,
          hopSize: 512,
          minFreq: 55.0,
          maxFreq: 380.0,
          yinThreshold: 0.14,
          smoothingWindow: 5,
        );
      }
    } on PlatformException {
      // Fallback to default 44100 Hz if native query is unavailable
    }

    if (!await Permission.microphone.request().isGranted) {
      state = state.copyWith(isStreamActive: false);
      return;
    }

    _resetTrackingState();
    _yinEngine.reset();

    await _audioCapture.start(
      _listener,
      _onError,
      sampleRate: _sampleRate,
      bufferSize: 2048,
    );

    state = state.copyWith(isRecording: true);
  }

  /// Stops audio capture and resets all internal detection timers
  void stop() {
    if (!state.isStreamActive) return;
    _audioCapture.stop();
    _yinEngine.reset();
    _resetTrackingState();

    state = state.copyWith(
      isRecording: false,
      isStreamActive: false,
      isDetected: false,
    );
  }

  /// Clears temporary tracking state after a chant is counted, rejected, or cancelled
  void _resetTrackingState() {
    _chantStartTimeMs = null;
    _silenceStartTimeMs = null;
    _lastVocalTimestampMs = null;
    _recentPitches.clear();
    _fourthSecRms = null;
    _softTailDurationMs = 0;
    _lastVocalRms = 0.0;
    _smoothedRms = 0.0;
    glowIntensity.value = 0.0;
  }

  void resetCount() {
    if (state.omCount != 0) {
      state = state.copyWith(omCount: 0);
    }
  }

  void incrementCount() {
    state = state.copyWith(omCount: state.omCount + 1);
  }

  void decrementCount() {
    if (state.omCount > 0) {
      state = state.copyWith(omCount: state.omCount - 1);
    }
  }

  bool togglePausePlay() {
    if (state.isStreamActive) {
      stop();
      return false;
    } else {
      start();
      return true;
    }
  }

  bool _isPitchFlat(double newFreq) {
    _recentPitches.add(newFreq);
    if (_recentPitches.length > 8) {
      _recentPitches.removeAt(0);
    }
    if (_recentPitches.length < 3) return true;

    final double minP = _recentPitches.reduce(math.min);
    final double maxP = _recentPitches.reduce(math.max);
    return (maxP - minP) <= _maxPitchSpreadHz;
  }

  /// Smooths raw RMS via EMA and throttles UI updates to ~20Hz with a deadband
  void _updateGlowIntensity(double rawRms, bool isGlowing, int nowMs) {
    if (!isGlowing) {
      if (glowIntensity.value != 0.0) {
        _smoothedRms = 0.0;
        glowIntensity.value = 0.0;
      }
      return;
    }

    // Normalize vocal RMS relative to adaptive noise floor
    final double minFloor = _noiseFloorRms * 1.8 + 0.008;
    final double normalized = ((rawRms - minFloor) / 0.18).clamp(0.15, 1.0);

    // Exponential Moving Average (EMA) to eliminate micro-fluctuations
    _smoothedRms = (0.25 * normalized) + (0.75 * _smoothedRms);

    // Emit at most once every 50ms and only if intensity changed by >= 3%
    if (nowMs - _lastGlowEmitMs >= 50 &&
        (_smoothedRms - glowIntensity.value).abs() >= 0.03) {
      _lastGlowEmitMs = nowMs;
      glowIntensity.value = _smoothedRms;
    }
  }

  /// Real-time audio buffer callback invoked continuously while recording is active
  void _listener(dynamic obj) {
    if (!state.isStreamActive) return;

    final Float32List buffer = obj is Float32List
        ? obj
        : Float32List.fromList(List<double>.from(obj));

    final PitchResult res = _yinEngine.process(buffer);

    _lastFreq = res.frequency;
    _lastClarity = res.clarity;
    _lastRms = res.rms;

    if (res.clarity < 0.60 && res.rms > 0.0001) {
      _noiseFloorRms = (_noiseFloorRms * 0.92) + (res.rms * 0.08);
    }

    final double startRmsGate = (_noiseFloorRms * 2.0 + 0.012).clamp(
      0.015,
      0.08,
    );
    final double fadeTailRmsGate = (_noiseFloorRms * 1.8 + 0.008).clamp(
      0.010,
      0.03,
    );

    final bool isChantActive = _chantStartTimeMs != null;

    final bool isStrongDrone =
        res.rms >= startRmsGate &&
        res.clarity >= _startMinClarity &&
        res.frequency >= _minVocalFreq &&
        res.frequency <= _maxVocalFreq;

    final bool isFadingTail =
        isChantActive &&
        res.rms >= fadeTailRmsGate &&
        res.clarity >= _fadeMinClarity &&
        res.frequency >= _minVocalFreq &&
        res.frequency <= _maxVocalFreq;

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    bool glowingUi = false;

    if (isStrongDrone || isFadingTail) {
      if (_isPitchFlat(res.frequency)) {
        _silenceStartTimeMs = null;
        _chantStartTimeMs ??= nowMs;
        glowingUi = true;

        final int deltaMs = _lastVocalTimestampMs != null
            ? (nowMs - _lastVocalTimestampMs!).clamp(0, _maxFrameDeltaMs)
            : 0;

        final int activeChantMs = nowMs - _chantStartTimeMs!;

        if (activeChantMs >= _minChantDurationMs) {
          if (_fourthSecRms == null) {
            _fourthSecRms = res.rms;
          } else {
            if (res.rms <= _fourthSecRms! * _softTailRmsRatio) {
              _softTailDurationMs += deltaMs;
            } else if (res.rms > _fourthSecRms! * _tailResetRmsRatio) {
              _softTailDurationMs = 0;
            }
          }
        }

        _lastVocalRms = res.rms;
        _lastVocalTimestampMs = nowMs;
      } else {
        _resetTrackingState();
      }
    } else {
      if (_chantStartTimeMs != null) {
        _silenceStartTimeMs ??= nowMs;
        final int silenceElapsedMs = nowMs - _silenceStartTimeMs!;

        if (silenceElapsedMs <= _maxLipTransitionMs) {
          glowingUi = true;
        } else if (silenceElapsedMs >= _endSilenceDurationMs) {
          final bool hasValidSoftTail =
              _fourthSecRms != null &&
              _softTailDurationMs >= _minSoftTailDurationMs;

          if (hasValidSoftTail) {
            state = state.copyWith(
              omCount: state.omCount + 1,
              isDetected: false,
            );
            debugPrint(
              'OM / Bhramari Counted! RefRMS: ${_fourthSecRms!.toStringAsFixed(3)} -> EndRMS: ${_lastVocalRms.toStringAsFixed(3)} | SoftTail: ${_softTailDurationMs}ms',
            );
          } else if (_fourthSecRms != null) {
            debugPrint(
              'Rejected Sudden Stop | RefRMS: ${_fourthSecRms!.toStringAsFixed(3)} | SoftTail: ${_softTailDurationMs}ms/${_minSoftTailDurationMs}ms',
            );
          }
          _resetTrackingState();
        }
      }
    }

    // Update smooth glow pulse without triggering Riverpod rebuilds
    _updateGlowIntensity(res.rms, glowingUi, nowMs);

    if (state.isDetected != glowingUi) {
      state = state.copyWith(isDetected: glowingUi);
    }
  }

  double getRawFreq() => _lastFreq;
  double getRawMag() => _lastRms;
  double getRawClarity() => _lastClarity;

  void _onError(Object e) {
    debugPrint('Audio Capture Error: $e');
  }
}

final omDetectionControllerProvider =
    NotifierProvider.autoDispose<OmDetectionController, OmDetectionState>(
      OmDetectionController.new,
    );
