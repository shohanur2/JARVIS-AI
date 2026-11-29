import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wake_word_flutter/wake_word_flutter.dart';

/// Offline "Hey Jarvis" detection using the openWakeWord-compatible engine.
/// The small classifier is downloaded once from the official openWakeWord
/// release; detection itself runs locally on the device.
class WakeWordService {
  static const String _modelUrl =
      'https://github.com/dscripka/openWakeWord/releases/download/'
      'v0.5.1/hey_jarvis_v0.1.tflite';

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
      _detector ??= await _loadDetector();
      _detectionSubscription ??= _detector!.detections.listen((_) {
        onDetected();
      });

      final started = await _detector!.start();
      _running = started;
      if (!started) {
        onError('Microphone permission is required for wake-word detection.');
      }
    } catch (error) {
      _running = false;
      onError('Could not start offline Jarvis detection: $error');
    }
  }

  Future<WakeWordDetector> _loadDetector() async {
    final directory = await getApplicationSupportDirectory();
    final modelFile = File('${directory.path}/hey_jarvis_v0.1.tflite');

    if (!await modelFile.exists() || await modelFile.length() == 0) {
      final client = HttpClient();
      try {
        final request = await client.getUrl(Uri.parse(_modelUrl));
        request.followRedirects = true;
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException(
            'Wake-word model download failed (HTTP ${response.statusCode}).',
          );
        }

        final sink = modelFile.openWrite();
        await response.pipe(sink);
        if (await modelFile.length() == 0) {
          await modelFile.delete();
          throw const FormatException('Downloaded wake-word model is empty.');
        }
      } finally {
        client.close(force: true);
      }
    }

    return WakeWordDetector.loadFromFile(
      modelFile,
      threshold: 0.50,
      refractory: const Duration(milliseconds: 1600),
      gain: 1.0,
    );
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
