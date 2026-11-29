import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wake_word_flutter/wake_word_flutter.dart';

/// Offline single-word "Jarvis" detection using the supplied openWakeWord model.
class WakeWordService {
  static const String _modelAsset =
      'assets/wakewords/Jarvis_20260313_215039.tflite';

  WakeWordDetector? _detector;
  StreamSubscription<WakeWordDetection>? _detectionSubscription;
  bool _running = false;

  bool get isRunning => _running;

  Future<void> start({
    required VoidCallback onDetected,
    required ValueChanged<String> onError,
  }) async {
    if (_running) return;

    try {
      _detector ??= await WakeWordDetector.loadFromAsset(
        _modelAsset,
        threshold: 0.50,
        refractory: const Duration(milliseconds: 1600),
        gain: 1.0,
      );
      _detectionSubscription ??= _detector!.detections.listen((detection) {
        if (!_running) return;
        onDetected();
      });

      final started = await _detector!.start();
      _running = started;
      if (!started) {
        onError('Microphone permission is required for Jarvis wake-word detection.');
      }
    } catch (error) {
      _running = false;
      onError('Could not start offline Jarvis detection: $error');
    }
  }

  Future<void> stop() async {
    final detector = _detector;
    if (detector == null) {
      _running = false;
      return;
    }
    await detector.stop();
    _running = false;
  }

  Future<void> dispose() async {
    _running = false;
    await _detectionSubscription?.cancel();
    _detectionSubscription = null;
    await _detector?.dispose();
    _detector = null;
  }
}
