import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:porcupine_flutter/porcupine_error.dart';
import 'package:porcupine_flutter/porcupine_manager.dart';

/// Offline wake-word detector for the custom Jarvis .ppn model.
///
/// This first integration runs while the Flutter app process is active.
/// A dedicated Android microphone foreground service is a separate next step.
class WakeWordService {
  WakeWordService({
    String? accessKey,
  }) : _accessKey = accessKey ??
            const String.fromEnvironment('PICOVOICE_ACCESS_KEY');

  final String _accessKey;
  PorcupineManager? _manager;
  bool _running = false;

  bool get isRunning => _running;

  Future<void> start({
    required String keywordModelPath,
    required VoidCallback onDetected,
    required ValueChanged<String> onError,
  }) async {
    if (_running) return;

    if (_accessKey.isEmpty) {
      onError(
        'Picovoice AccessKey is missing. Add PICOVOICE_ACCESS_KEY as a '
        'GitHub Actions secret and rebuild the app.',
      );
      return;
    }

    final model = File(keywordModelPath);
    if (!await model.exists()) {
      onError('Jarvis keyword model (.ppn) was not found.');
      return;
    }

    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      onError('Microphone permission is required for wake-word detection.');
      return;
    }

    try {
      _manager = await PorcupineManager.fromKeywordPaths(
        _accessKey,
        [keywordModelPath],
        (keywordIndex) {
          if (keywordIndex == 0) onDetected();
        },
        errorCallback: (PorcupineException error) {
          _running = false;
          onError(error.message);
        },
      );
      await _manager!.start();
      _running = true;
    } catch (error) {
      _running = false;
      onError('Could not start Jarvis wake-word engine: $error');
      await _releaseManager();
    }
  }

  Future<void> stop() async {
    final manager = _manager;
    if (manager == null) {
      _running = false;
      return;
    }

    try {
      if (_running) await manager.stop();
    } catch (_) {
      // Continue releasing native resources even if stopping audio fails.
    } finally {
      _running = false;
      await _releaseManager();
    }
  }

  Future<void> _releaseManager() async {
    final manager = _manager;
    _manager = null;
    if (manager != null) {
      try {
        await manager.delete();
      } catch (_) {
        // Native resources may already have been released by the plugin.
      }
    }
  }

  Future<void> dispose() => stop();
}
